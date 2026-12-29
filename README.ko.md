<div align="center">

<img src="assets/windows/banner-ko.png" width="100%" alt="PokeTokenBar for Windows: AI 코딩에 쓴 토큰으로 포켓몬을 키우는 윈도우 트레이 앱">

# PokeTokenBar for Windows

[![Release](https://img.shields.io/github/v/release/ssoya-nomnom/PokeTokenBar-Windows?color=c12a30&label=release)](https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/latest)
[![Windows](https://img.shields.io/badge/Windows-10%2B-0078d4)](#설치)
[![License](https://img.shields.io/badge/license-MIT-3fb950)](LICENSE)

<a href="https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/latest"><img src="assets/windows/download-ko.png" height="56" alt="윈도우용 다운로드"></a>

[화면](#화면) · [옵시디언·herdr](#옵시디언과-herdr에서도-보입니다) · [설치](#설치) · [출처](#출처) · [English](README.md)

</div>

> 원작은 [chattymin/PokeTokenBar](https://github.com/chattymin/PokeTokenBar)(macOS)입니다. 이 저장소는 그 앱의 비공식 윈도우 버전이에요. 자세한 내용은 [출처](#출처)에 적어 뒀습니다.

## 맥이 없어서 시작했습니다

클로드를 공부하던 중에 회사 상사분이 PokeTokenBar라는 앱을 추천해 주셨습니다. 쓴 토큰으로 포켓몬을 키우는 앱인데, 너무 재밌어 보여서 바로 다운받았어요. 그런데 **맥 전용**이더라고요. 저는 윈도우를 씁니다.

그래도 너무 쓰고 싶었습니다. 찾아보니 [WniizMaster](https://github.com/WniizMaster) 님이 원작에 올린 [윈도우 포팅 PR](https://github.com/chattymin/PokeTokenBar/pull/114)이 합쳐지지 않고 닫혀 있었어요. 그 코드를 가져와 클로드와 씨름하며 제 PC에서 돌아가게 만들었습니다.

팀에 공유했더니 다들 좋아했고, 버그가 좀 있어서 계속 고쳐 가며 썼습니다.

그렇게 5개월쯤 쓰는 사이 AI 성능도 많이 올라왔고, 마침 개인 프로젝트로 도트 게임을 만들고 있어서 이 앱도 제대로 손보고 싶어졌어요. 그래서 2.0에서 화면을 통째로 도감 모양으로 바꿨습니다. 자주 보게 되는 항목과 포켓몬이 보이는 모습에 제일 신경을 썼어요.

팀원들은 도감을 구경하면서 뭐가 있는지 찾아보는 걸 재밌어했습니다. 이제 다른 분들도 써 보시라고 올려 봅니다.

## 이렇게 자랍니다

<img src="assets/windows/grow-ko.gif" width="100%" alt="알에서 파이리, 리자드, 리자몽을 거쳐 도감에 등록되는 과정">

- **평소처럼 코딩하면 됩니다.** Claude Code, Codex, Gemini CLI, OpenCode, Hermes Agent가 PC에 남긴 기록을 앱이 읽어요.
- **1~5세대 포켓몬이 나옵니다.** 희귀할수록 보기 어렵고, 64번에 한 번꼴로 이로치가 태어나요.
- **끝까지 키우면 도감으로 졸업합니다.** 그리고 새 알이 옵니다.

## 화면

<table>
<tr>
<td width="36%" align="center"><img src="assets/windows/home-ko.png" width="260" alt="홈 화면"></td>
<td width="64%" valign="middle">

### 지금 더 써도 되는지 바로 보이게

제일 자주 보는 건 결국 한도였어요. 그래서 Claude의 5시간 한도와 주간 한도를 쓴 양 대신 **남은 양**으로 크게 보여 줍니다.

HP 바처럼 줄어들고, 30% 이하로 남으면 노랑, 10% 이하면 빨강이 됩니다. 도감 위쪽 램프도 같은 색으로 켜져요.

오늘, 이번 주, 이번 달에 쓴 토큰과 비용도 같이 나옵니다.

</td>
</tr>
<tr>
<td width="36%" align="center"><img src="assets/windows/dex-ko.png" width="260" alt="도감 화면"></td>
<td width="64%" valign="middle">

### 언제 잡았는지까지 남는 도감

전설, 희귀, 고급, 일반으로 나누고 등록한 날짜를 같이 적었습니다.

빈칸은 물음표로 남아 있어서 괜히 채우고 싶어집니다.

</td>
</tr>
<tr>
<td width="36%" align="center"><img src="assets/windows/shop-ko.png" width="260" alt="상점 화면"></td>
<td width="64%" valign="middle">

### 쓴 토큰이 돈이 되는 상점

지금까지 쓴 토큰으로 아이템을 삽니다. 성격을 바꾸는 민트부터, 이로치 확률을 1/64에서 1/48로 올려 주는 부적까지 있어요.

Claude 한도를 끝까지 쓰면 **이상한 사탕**을 받아요. 5시간 한도는 1개, 주간 한도는 5개입니다.

한도가 막혀서 속상할 때 받는 위로금 정도로 생각해 주세요.

</td>
</tr>
</table>

### 퇴근 한 시간 전에는 노을이 집니다

<img src="assets/windows/day-ko.png" width="100%" alt="낮, 오후, 노을, 밤 배경">

제가 제일 좋아하는 기능이에요. 배경이 해가 아니라 **퇴근 시간**에 맞춰 바뀝니다.

저희 회사 기준이라 18시 퇴근으로 고정돼 있고, 수요일과 금요일은 17시 퇴근에 맞춰 한 시간씩 당겨져요. 아직 설정에서 바꿀 수는 없습니다.

### 스킨 3종

<img src="assets/windows/skin-ko.png" width="100%" alt="빨강, 검정, 심플 스킨">

기본은 빨강이고 설정에서 바꿀 수 있습니다. 도감이 부담스러운 분은 심플을 쓰세요.

### 그 밖에

- 트레이 아이콘에서 포켓몬이 움직입니다. 마우스를 올리면 오늘 토큰과 남은 한도가 보여요.
- Claude 주간 한도가 얼마 안 남았을 때, 부화하거나 진화할 때 알림이 옵니다.
- 새 버전이 나오면 구석에 작은 도감이 뜹니다. **받기**를 누르면 설치까지 알아서 합니다.
- 한국어, 영어, 일본어를 지원합니다.

## 옵시디언과 herdr에서도 보입니다

<img src="assets/windows/obsidian-ko.png" width="280" align="right" alt="옵시디언 노트로 보는 포켓몬과 남은 한도">

트레이를 누르는 것도 귀찮을 때가 있어서, 늘 띄워 두는 창에 붙였습니다. 포켓몬, 오늘 토큰, 남은 한도가 똑같이 나오고 노을도 같이 집니다.

### 옵시디언

포켓몬 카드가 노트 한 장으로 들어갑니다. [옵시디언](https://obsidian.md) 옆 창에 띄워 두면 앱이 알아서 갱신해요. 플러그인은 필요 없습니다.

1. `%LOCALAPPDATA%\PokeTokenBar` 폴더에 `obsidian-vault.txt` 파일을 만듭니다.
2. 보관함 폴더의 전체 경로를 한 줄로 적습니다. (예: `C:\Users\me\Documents\MyVault`)
3. 다음 새로고침 때 보관함에 `PokeTokenBar.md`가 생깁니다.

앱이 이 노트를 매번 덮어쓰니 다른 메모는 적지 마세요.

### herdr

코딩 에이전트를 여러 개 돌리는 [herdr](https://herdr.dev) 데스크톱 앱을 쓰신다면, 사이드바에 포켓몬 카드를 넣을 수 있어요.

1. 이 저장소의 [`integrations/herdr/poke-card`](integrations/herdr/poke-card) 폴더를 `%USERPROFILE%\.config\herdr-app\mods`에 복사합니다.
2. 쓰고 있는 herdr 레이아웃의 사이드바에 `poke-card` 모드를 넣습니다. 높이는 652px 정도면 다 보입니다.

그림을 그리는 데 Python과 NumPy, Pillow가 필요합니다.

### 다른 곳에 붙이고 싶다면

앱이 새로고침할 때마다 `%LOCALAPPDATA%\PokeTokenBar\status.json`에 지금 상태를 적어 둡니다. herdr 카드도 이 파일을 읽어요. 다른 곳에 붙이셨다면 이슈로 자랑해 주세요.

<br clear="right">

## 설치

1. [최신 릴리스](https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/latest)에서 `PokeTokenBar-Setup-버전.exe`를 받습니다.
2. 실행합니다. 관리자 권한은 필요 없어요.
3. 작업 표시줄 오른쪽 트레이에 생긴 아이콘을 누르면 됩니다. 안 보이면 `^` 안에 숨어 있을 수 있어요.

코드 서명을 하지 않은 앱이라 Windows SmartScreen 경고가 뜰 수 있습니다. 괜찮다고 판단되면 **추가 정보 → 실행**을 누르세요. 찜찜하면 코드를 보고 직접 빌드하셔도 됩니다.

도감 모양 화면에는 Microsoft WebView2가 필요합니다. 없는 PC에서는 예전 기본 화면으로 열려요.

## 알아 두실 점

- 남은 한도는 **Claude만** 보입니다. Codex는 윈도우에서 한도를 불러오지 못해 토큰 사용량만 나와요.
- 한도 조회는 Claude의 비공식 주소를 씁니다. 그쪽이 바뀌면 안 보일 수 있습니다.
- 비용은 토큰 수로 계산한 추정치라 실제 청구 금액과 다를 수 있습니다.

## 내 데이터는 어디로 가나요

토큰 사용량은 내 PC에 있는 기록 파일에서 읽고, 어디에도 올리지 않습니다. 인터넷은 아래 용도로만 씁니다.

| 연결하는 곳 | 이유 |
|---|---|
| Anthropic | Claude 남은 한도 조회. Claude Code가 PC에 저장한 로그인 정보를 사용 |
| PokéAPI, GitHub | 포켓몬 정보와 그림, 아이템 아이콘 받기 |
| GitHub | 새 버전 확인과 다운로드 |

<details>
<summary><b>직접 빌드하기</b></summary>

<br>

Windows용 Swift 6이 필요하고, 설치 파일을 만들려면 [Inno Setup](https://jrsoftware.org/isinfo.php)도 필요합니다.

```powershell
swift build -c release
swift test
.\scripts\build-win-installer.ps1 -Version 2.0.2 -OutDir C:\ptb-out
```

`-Version`은 `WindowsUpdate.swift`에 적힌 버전과 같아야 합니다.

</details>

## 출처

이 앱은 제가 처음부터 만든 게 아닙니다. 순서대로 적으면 이렇습니다.

| 누가 | 무엇을 |
|---|---|
| [chattymin/PokeTokenBar](https://github.com/chattymin/PokeTokenBar)와 기여자분들 | 토큰으로 포켓몬을 키운다는 아이디어, macOS 원작 앱, 사용량 계산과 육성 로직 |
| [WniizMaster](https://github.com/WniizMaster) | 첫 윈도우 포팅 ([PR #114](https://github.com/chattymin/PokeTokenBar/pull/114)) |
| 이 저장소 | 도감 화면과 스킨, 퇴근 시간 배경, 남은 한도 표시, 업데이트 방식, 옵시디언·herdr 연동, 윈도우 버그 수정 |

2.0 작업은 Claude Code와 같이 했습니다. 포켓몬 정보와 그림은 [PokéAPI](https://pokeapi.co/), 글꼴은 [Galmuri](https://github.com/quiple/galmuri)와 [Pretendard](https://github.com/orioncactus/pretendard)(SIL OFL 1.1)를 씁니다.

맥을 쓰신다면 [원작](https://github.com/chattymin/PokeTokenBar)을 설치하시고, 거기에도 스타를 눌러 주세요. 그 앱이 없었으면 이것도 없었습니다.

## 라이선스

코드는 원작과 같은 [MIT 라이선스](LICENSE)입니다. 포켓몬 이름과 그림에는 적용되지 않습니다.

비공식, 비상업 팬 프로젝트이며 Nintendo, Game Freak, Creatures Inc., The Pokémon Company와 아무 관계가 없습니다. 포켓몬 관련 권리는 각 권리자에게 있습니다. 앱 아이콘을 뺀 포켓몬 그림은 설치 파일에 넣지 않고, 앱이 실행될 때 PokéAPI에서 받아 옵니다. 이 문서의 스크린샷은 기능 설명용이고, 화면 속 숫자는 예시입니다. 권리자께서 문제가 있다고 보시면 이슈로 알려 주세요. 바로 조치하겠습니다.

---

버그나 아이디어는 [이슈](https://github.com/ssoya-nomnom/PokeTokenBar-Windows/issues)에 편하게 남겨 주세요. 재밌게 쓰셨다면 스타 하나 부탁드려요. 팀에 자랑하겠습니다.
