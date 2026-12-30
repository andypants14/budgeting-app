# Budget

A small iPhone app that shows how much you have left to spend, in the app and on the lock screen.

- Set the most you want to spend each month.
- Type in each purchase, and it comes off the total.
- Start a new month whenever you like. Nothing resets by itself.
- Ask Claude for a change from your phone. Changes to the screens arrive without reinstalling.

**To install it from a Windows PC, follow [docs/INSTALL.md](docs/INSTALL.md).** It needs iOS 17 or later.

## Privacy

Your budget is stored only on the phone. The app makes one kind of network request, which downloads the latest screens from this repository and sends nothing about you. The screens themselves are blocked from the internet.

## How updates work

The screens are one web page, `screens/index.html`, stored on the phone. When a change to it reaches the default branch, the Screens workflow tests it and publishes it to the `screens` release. The app checks there when it opens. If a new version doesn't start, the app goes back to the last one that worked.

| Folder | What it holds | Reaches the phone by |
| --- | --- | --- |
| `screens` | Every screen, the budget rules and the widget's wording, with tests | Update, no install |
| `App` | The iPhone app that shows the screens and saves the budget | New install |
| `Widget`, `Shared` | The lock screen widget's layout | New install |

To test the screens, run `npm install --no-save playwright` and `node --test screens/tests/*.test.js`.
`project.yml` describes the Xcode project, which [XcodeGen](https://github.com/yonaskolb/XcodeGen) generates. The Build workflow tests the app on a simulated iPhone and publishes `Budget.ipa`.
If the screens start to rely on something new in `App`, raise both `ScreenHost.bridgeVersion` and `needs` in `scripts/pack-screens.sh`.
