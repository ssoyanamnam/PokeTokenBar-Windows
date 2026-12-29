<div align="center">

<img src="assets/windows/banner-en.png" width="100%" alt="PokeTokenBar for Windows: a Windows tray app that raises Pokémon on the tokens you spend coding with AI">

# PokeTokenBar for Windows

[![Release](https://img.shields.io/github/v/release/ssoya-nomnom/PokeTokenBar-Windows?color=c12a30&label=release)](https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/latest)
[![Windows](https://img.shields.io/badge/Windows-10%2B-0078d4)](#install)
[![License](https://img.shields.io/badge/license-MIT-3fb950)](LICENSE)

<a href="https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/latest"><img src="assets/windows/download-en.png" height="56" alt="Download for Windows"></a>

[Screens](#screens) · [Obsidian & herdr](#works-with-obsidian-and-herdr) · [Install](#install) · [Credits](#credits) · [한국어](README.ko.md)

</div>

> The original app is [chattymin/PokeTokenBar](https://github.com/chattymin/PokeTokenBar) for macOS. This repository is an unofficial Windows version of it. See [Credits](#credits) for who made what.

## It started because I don't own a Mac

I was learning Claude when my boss at work recommended an app called PokeTokenBar. It raises Pokémon on the tokens you spend, and it looked so fun that I downloaded it right away. Then I found out it was **Mac only**. I'm on Windows.

I still really wanted to use it. It turned out [WniizMaster](https://github.com/WniizMaster) had sent the original project a [pull request with a Windows port](https://github.com/chattymin/PokeTokenBar/pull/114), but it had been closed without being merged. I took that code and wrestled with it alongside Claude until it ran on my PC.

I shared it with my team and they liked it. It had its share of bugs, so I kept fixing things as we used it.

About five months in, AI had gotten a lot better, and I was making a pixel art game as a side project, so I wanted to give this app a proper update too. In 2.0 I turned the whole window into a Pokédex. I put the most care into the things I check often and how the Pokémon look.

My teammates had fun browsing the Pokédex to see what was in there. Now I'm putting it up for everyone else to try.

## How it grows

<img src="assets/windows/grow-en.gif" width="100%" alt="From an egg to Charmander, Charmeleon and Charizard, then into the Pokédex">

- **Just code as usual.** The app reads the logs that Claude Code, Codex, Gemini CLI, OpenCode and Hermes Agent already leave on your PC.
- **You get Pokémon from Gen 1 to 5.** The rarer ones are harder to come by, and about one in 64 is shiny.
- **Raise one all the way and it graduates to your Pokédex.** Then a new egg arrives.

## Screens

<table>
<tr>
<td width="36%" align="center"><img src="assets/windows/home-en.png" width="260" alt="Home screen"></td>
<td width="64%" valign="middle">

### Can I keep going?

What I checked most was the limit. So Claude's 5-hour and weekly limits are shown large, as what you have **left** rather than what you've used.

They drain like an HP bar, turning yellow at 30% and red at 10%. The lamp on top of the Pokédex lights up in the same color.

Tokens and cost for today, this week and this month are there too.

</td>
</tr>
<tr>
<td width="36%" align="center"><img src="assets/windows/dex-en.png" width="260" alt="Pokédex screen"></td>
<td width="64%" valign="middle">

### A Pokédex that remembers the date

Pokémon are grouped into Legendary, Rare, Uncommon and Common, each with the date it was added.

Empty slots stay as question marks, which makes you want to fill them.

</td>
</tr>
<tr>
<td width="36%" align="center"><img src="assets/windows/shop-en.png" width="260" alt="Shop screen"></td>
<td width="64%" valign="middle">

### A shop that takes used tokens

You buy items with the tokens you've already used, from a Mint that changes your Pokémon's nature to a charm that raises shiny odds from 1/64 to 1/48.

Use up a Claude limit completely and you get **Rare Candy**: one for the 5-hour limit, five for the weekly one.

Think of it as a consolation prize for getting locked out.

</td>
</tr>
</table>

### The sun sets an hour before I leave work

<img src="assets/windows/day-en.png" width="100%" alt="Day, afternoon, dusk and night backgrounds">

This one is my favorite. The background follows **the end of the workday**, not the actual sun.

It's set to my office's hours, so the day ends at 6 PM, and afternoon, dusk and night all come an hour earlier on Wednesdays and Fridays. You can't change that in Settings yet.

### Three skins

<img src="assets/windows/skin-en.png" width="100%" alt="Red, black and simple skins">

Red is the default, and you can switch in Settings. If a whole Pokédex on your screen is a bit much, go with Simple.

### Also

- Your Pokémon moves in the tray icon. Hover over it to see today's tokens and the limit you have left.
- You get a notification when your weekly Claude limit is running low, and when your Pokémon hatches or evolves.
- When a new version is out, a small Pokédex pops up in the corner. Press **Get** and it takes care of the install.
- Available in Korean, English and Japanese.

## Works with Obsidian and herdr

<img src="assets/windows/obsidian-en.png" width="280" align="right" alt="Pokémon and remaining limits in an Obsidian note">

Sometimes even clicking the tray is too much, so I added it to the windows I always keep open. You see the same Pokémon, today's tokens and remaining limits, and the sun sets there too.

### Obsidian

Your Pokémon card becomes a note. Keep it open in a side pane in [Obsidian](https://obsidian.md) and the app updates it for you. No plugin needed.

1. Create a file named `obsidian-vault.txt` in `%LOCALAPPDATA%\PokeTokenBar`.
2. Put the full path to your vault folder on a single line, such as `C:\Users\me\Documents\MyVault`.
3. `PokeTokenBar.md` appears in your vault at the next refresh.

The app overwrites this note every time, so don't keep anything else in it.

### herdr

If you run your coding agents in the [herdr](https://herdr.dev) desktop app, you can put the Pokémon card in its sidebar.

1. Copy the [`integrations/herdr/poke-card`](integrations/herdr/poke-card) folder from this repository into `%USERPROFILE%\.config\herdr-app\mods`.
2. Add the `poke-card` mod to the sidebar of the herdr layout you use. A height of about 652px fits everything.

It needs Python with NumPy and Pillow to draw the artwork.

### Anywhere else

On every refresh the app writes its current state to `%LOCALAPPDATA%\PokeTokenBar\status.json`. The herdr card reads that same file. If you hook it up to something else, show it off in an issue.

<br clear="right">

## Install

1. Download `PokeTokenBar-Setup-<version>.exe` from the [latest release](https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/latest).
2. Run it. You don't need admin rights.
3. Click the new icon in the system tray, at the right end of the taskbar. If you don't see it, look behind the `^` arrow.

The app isn't code-signed, so Windows SmartScreen may show a warning. If you're comfortable with that, choose **More info → Run anyway**. If not, you can read the code and build it yourself.

The Pokédex window needs Microsoft WebView2. On a PC without it, the app opens the older, plainer window instead.

## Good to know

- The remaining limit is shown for **Claude only**. Codex limits can't be loaded on Windows, so Codex shows token usage alone.
- Limits come from an unofficial Claude endpoint. If that changes, they may stop showing.
- Cost is an estimate based on token counts and may differ from your actual bill.

## Where your data goes

Token usage is read from log files on your PC and isn't uploaded anywhere. The app goes online only for these:

| Connects to | Why |
|---|---|
| Anthropic | To check your remaining Claude limit, using the login Claude Code saved on your PC |
| PokéAPI, GitHub | To download Pokémon data, sprites and item icons |
| GitHub | To check for and download new versions |

<details>
<summary><b>Build from source</b></summary>

<br>

You need Swift 6 for Windows, plus [Inno Setup](https://jrsoftware.org/isinfo.php) if you want to make the installer.

```powershell
swift build -c release
swift test
.\scripts\build-win-installer.ps1 -Version 2.0.2 -OutDir C:\ptb-out
```

`-Version` must match the version in `WindowsUpdate.swift`.

</details>

## Credits

I didn't build this from scratch. In order:

| Who | What |
|---|---|
| [chattymin/PokeTokenBar](https://github.com/chattymin/PokeTokenBar) and its contributors | The idea of raising Pokémon on tokens, the original macOS app, the usage tracking and the growth logic |
| [WniizMaster](https://github.com/WniizMaster) | The first Windows port ([PR #114](https://github.com/chattymin/PokeTokenBar/pull/114)) |
| This repository | The Pokédex window and skins, the end-of-workday background, limits shown as what's left, the update flow, Obsidian and herdr support, and Windows bug fixes |

I made 2.0 together with Claude Code. Pokémon data and sprites come from [PokéAPI](https://pokeapi.co/), and the fonts are [Galmuri](https://github.com/quiple/galmuri) and [Pretendard](https://github.com/orioncactus/pretendard) (SIL OFL 1.1).

If you're on a Mac, install [the original](https://github.com/chattymin/PokeTokenBar) and give it a star too. This wouldn't exist without it.

## License

The code is under the [MIT License](LICENSE), same as the original. That doesn't cover Pokémon names or artwork.

This is an unofficial, non-commercial fan project with no connection to Nintendo, Game Freak, Creatures Inc. or The Pokémon Company. All Pokémon rights belong to their respective owners. Apart from the app icon, Pokémon artwork isn't included in the installer; the app downloads it from PokéAPI when it runs. Screenshots here are only to show how the app works, and the numbers in them are examples. If you hold the rights and have a concern, please open an issue and I'll act on it right away.

---

Bugs and ideas are welcome in [Issues](https://github.com/ssoya-nomnom/PokeTokenBar-Windows/issues). If you enjoy it, please leave a star. I'll be showing it off to my team.
