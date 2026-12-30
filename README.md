# Budget

A small iPhone app that shows how much you have left to spend this month, in the app and on the lock screen.

- Set the most you want to spend each month.
- Type in each purchase, and it comes off the total.
- The amount left resets on the 1st, in the widget too.

Everything stays on the phone. The app has no accounts, makes no network requests and doesn't connect to a bank.

**To install it from a Windows PC, follow [docs/INSTALL.md](docs/INSTALL.md).** It needs iOS 17 or later.

## For developers

| Folder | What it holds |
| --- | --- |
| `BudgetCore` | Money and budget rules, with tests (`swift test --package-path BudgetCore`) |
| `App` | The app's screens |
| `Widget` | The lock screen widget |
| `Shared` | Code used by both, including how totals reach the widget |

`project.yml` describes the Xcode project, which [XcodeGen](https://github.com/yonaskolb/XcodeGen) generates.
GitHub Actions tests every push and, on the default branch, publishes `Budget.ipa` as a release.
