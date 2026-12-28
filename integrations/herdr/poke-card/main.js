// PokeTokenBar card for the Herdr sidebar. Reads status.json, which the PokeTokenBar app writes on
// every refresh, and draws it natively in the Herdr theme. Read-only.

import { View, div, image } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { theme, home, readTextFile, checking, exec } from "herdr";

const SOURCE = () => `${home()}/AppData/Local/PokeTokenBar/status.json`;
// Outside mods/: a file saved under mods/ reloads the mod (an endless loop).
const ART_DIR = "data/poke-card";
const POLL_MS = 20000;
const STRIP = 200; // height of the meadow, px

const RARITY = { legendary: "#f4c552", rare: "#74b9f2", uncommon: "#84d48b", common: "#c4bfae" };
const T = {
  ko: { legendary: "전설", rare: "희귀", uncommon: "고급", common: "일반", today: "오늘 토큰", h5: "5시간 한도", d7: "주간 한도", left: "남음",
    week: "이번 주", month: "이번 달", in: "입력", out: "출력", due: "곧 초기화", none: "아직 못 불러왔어요", as: (x) => `${x} 기준`,
    reset: (d, h, m) => `${d ? `${d}일 ${h}시간` : h ? `${h}시간 ${m}분` : `${m}분`} 뒤 초기화`,
    off: "PokeTokenBar를 켜면 여기에 나와요" },
  en: { legendary: "Legendary", rare: "Rare", uncommon: "Uncommon", common: "Common", today: "Today's tokens", h5: "5-hour limit", d7: "Weekly limit", left: "left",
    week: "Week", month: "Month", in: "in", out: "out", due: "Resetting soon", none: "Not loaded yet", as: (x) => `As of ${x}`,
    reset: (d, h, m) => `Resets in ${d ? `${d}d ${h}h` : h ? `${h}h ${m}m` : `${m}m`}`,
    off: "Start PokeTokenBar to see it here" },
  ja: { legendary: "伝説", rare: "レア", uncommon: "アンコモン", common: "ノーマル", today: "今日のトークン", h5: "5時間の上限", d7: "週間の上限", left: "残り",
    week: "今週", month: "今月", in: "入力", out: "出力", due: "まもなくリセット", none: "まだ取得できていません", as: (x) => `${x} 時点`,
    reset: (d, h, m) => `${d ? `${d}日${h}時間` : h ? `${h}時間${m}分` : `${m}分`}後にリセット`,
    off: "PokeTokenBarを起動すると表示されます" },
};
const hp = (left) => (left <= 10 ? "#ff8272" : left <= 30 ? "#f4c552" : "#6fd07a");
// The meadow follows the office day: dusk is the last hour of work (18:00, Wed and Fri 17:00).
// Same table as PokeTokenBar's popup and Obsidian note.
const look = (d) => {
  const h = d.getHours(), end = [3, 5].includes(d.getDay()) ? 17 : 18;
  return h < 6 || h >= end ? "night" : h >= end - 1 ? "dusk" : h >= end - 3 ? "afternoon" : "day";
};
const GRASS = { day: "#7fc664", afternoon: "#b6c458", dusk: "#9c924d", night: "#296054" };
const hhmm = (sec) => { const d = new Date(sec * 1000); return `${String(d.getHours()).padStart(2, "0")}:${String(d.getMinutes()).padStart(2, "0")}`; };

export default class PokeCard extends View {
  init(_props, cx) {
    this.data = null;
    this.raw = null;
    this.art = null;
    this.artKey = null;
    this.load(cx);
    if (checking()) return;
    cx.timer.every(POLL_MS, (cx) => this.load(cx));
  }

  load(cx) {
    cx.spawn(async (cx) => {
      try {
        const text = await readTextFile(SOURCE());
        if (text && text !== this.raw) {
          const d = JSON.parse(text);
          if (d.version === 1) { this.data = d; this.raw = text; }
        }
        const d = this.data;
        const now = look(new Date());
        const key = d && [now, d.sprite, ...d.evo.map((e) => e.src + e.kind)].join("|");
        if (d && key !== this.artKey && !checking()) {
          cx.notify();
          const root = `${home()}/.config/herdr-app`;
          const r = await exec("python", ["-I", `${root}/mods/poke-card/poke_assets.py`, root, d.spriteDir, JSON.stringify([d.sprite, d.evo, now])], { timeout: 30000 });
          const art = JSON.parse(r.stdout || "{}");
          if (art.scene) { this.art = art; this.look = now; this.artKey = key; }
          if (art.error) console.log(`poke-card: ${art.error}`);
        }
      } catch (e) {
        console.log(`poke-card: ${e?.message ?? e}`);
      }
      cx.notify(); // also moves the reset countdowns
    });
  }

  bar(pct, color, track) {
    return div().w_full().h(10).p(2).bg(track)
      .child(div().h_full().w(`${Math.max(0, Math.min(100, pct))}%`).bg(color));
  }

  pic(a) { return image(`${ART_DIR}/${a.file}`).w(a.w).h(a.h); }

  limit(t, L, name, l) {
    const c = l ? hp(l.left) : t.dim;
    let note = L.none;
    if (l) {
      const m = Math.ceil((l.reset * 1000 - Date.now()) / 60000);
      note = !l.reset ? " " : m <= 0 ? L.due : L.reset(Math.floor(m / 1440), Math.floor((m % 1440) / 60), m % 60);
    }
    return v_flex().flex_1().min_w(0).bg(t.raised).px(11).py(9).gap(4)
      .child(div().text_size(13).text_color(t.foreground).child(name))
      .child(h_flex().items_end().gap(5).text_color(c)
        .child(div().text_size(24).font_bold().child(l ? `${l.left}%` : "–"))
        .when(Boolean(l), (el) => el.child(div().pb(3).text_size(12).font_semibold().child(L.left))))
      .child(this.bar(l?.left ?? 0, c, t.background))
      .child(div().text_size(11.5).text_color(t.muted).truncate().child(note));
  }

  line(t, a, b) {
    const side = (parts) => h_flex().gap(7).children(parts.map((x) => div().child(x)));
    return h_flex().justify_between().gap(8).text_size(12).text_color(t.muted)
      .child(side(a)).child(side(b));
  }

  render() {
    const t = theme(), d = this.data, art = this.art;
    const root = v_flex().size_full().min_h(0).bg(t.chrome).overflow_y_scrollbar();
    const L = T[d?.lang] ?? T.ko;
    if (!d) return root.px(16).pt(8).child(div().text_color(t.dim).text_size(12).child(L.off));
    const s = art?.scene, sp = art?.sprite;
    const scene = div().relative().w_full().h(STRIP).flex_none().overflow_hidden().bg(GRASS[this.look] ?? GRASS.day)
      .when(Boolean(s), (el) => el.child(this.pic(s).absolute().left(0).bottom(0)))
      .when(Boolean(sp), (el) => el.child(this.pic(sp).absolute().left(s.padX - sp.w / 2).bottom(s.padY - (sp.air ?? 0))));
    const head = v_flex().px(16).pt(14).gap(7)
      .child(h_flex().justify_between().items_center().gap(8)
        .child(div().min_w(0).truncate().text_size(17).font_bold().text_color(t.foreground).child(`${d.shiny ? "★ " : ""}${d.name}`))
        .when(Boolean(d.rarity), (el) => el.child(div().flex_none().text_size(12).font_semibold().text_color(RARITY[d.rarity] ?? t.muted).child(L[d.rarity] ?? d.rarity))))
      .child(h_flex().justify_between().items_end().gap(8)
        .child(v_flex().pb(4).gap(4).text_size(12).text_color(t.muted).child(div().child(d.stage)).child(div().child(d.next)))
        // What the bar is filling towards: the next form's silhouette stands on its right end.
        .when(Boolean(art?.next), (el) => el.child(h_flex().items_end().gap(4).pb(4)
          .child(this.pic(art.next))
          .when(art.next.more > 0, (x) => x.child(div().text_size(12).text_color(t.muted).child(`+${art.next.more}`))))))
      .child(this.bar(d.progress * 100, "#3f9be0", t.raised));
    const c = d.providers.find((p) => p.parts);
    const u = d.usage;
    const body = v_flex().px(16).pt(16).pb(14).gap(16)
      .child(v_flex()
        .child(div().text_size(12).text_color(t.muted).child(L.today))
        .child(h_flex().items_end().justify_between()
          .child(div().text_size(30).font_bold().text_color(t.foreground).child(u.today))
          .child(div().pb(4).text_size(14).font_semibold().text_color(t.foreground).child(u.cost))))
      .when(Boolean(c), (el) => el.child(h_flex().gap(6).child(this.limit(t, L, L.h5, c.h5)).child(this.limit(t, L, L.d7, c.d7))))
      .child(v_flex().gap(7)
        .child(this.line(t, [L.week, u.week, u.weekCost], [L.month, u.month, u.monthCost]))
        .children(d.providers.flatMap((p) => [
          this.line(t, [p.name], [p.tokens, p.cost]),
          ...(p.parts ? [this.line(t, [`${L.in} ${p.parts[0]}`, `${L.out} ${p.parts[1]}`], [`cache w ${p.parts[2]}`, `r ${p.parts[3]}`])] : []),
        ]))
        .child(div().w_full().text_right().text_size(11).text_color(t.dim).child(L.as(hhmm(d.updated)))));
    return root.child(scene).child(head).child(body);
  }
}
