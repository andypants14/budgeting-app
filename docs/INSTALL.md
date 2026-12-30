# Install Budget from a Windows PC

This is free. It uses [iloader](https://github.com/nab138/iloader), which installs the app over a cable with your own Apple ID.

**The catch:** with a free Apple ID, Apple makes the app expire after 7 days. Renew it by installing it again over the top, or set up SideStore below to renew it on the iPhone. Your budget is kept as long as you don't delete the app.

iloader and SideStore are community projects, not made by Apple or by Claude, and they ask for your Apple ID to sign the app. If you'd rather not use your main Apple ID, make a second free one for this. Never type the password into a chat.

## Install the app

1. On the PC, install [iTunes from Apple](https://www.apple.com/itunes/download/win64).
2. Download iloader for Windows from [iloader.app](https://iloader.app) or its [GitHub releases](https://github.com/nab138/iloader/releases). Those are its only official sources.
3. Download [Budget.ipa](https://github.com/andypants14/budgeting-app/releases/latest/download/Budget.ipa).
4. Connect the iPhone by cable, unlock it and tap **Trust** if asked.
5. Open iloader, sign in with the Apple ID and select the iPhone.
6. Click **Import IPA** and pick `Budget.ipa`.
7. On the iPhone, open **Settings > General > VPN & Device Management**, tap the Apple ID and trust it.
8. Open **Settings > Privacy & Security > Developer Mode**, turn it on and restart when asked.
9. Open Budget and set your monthly limit.

## Add the widget

1. Touch and hold the lock screen, then tap **Customize > Lock Screen**.
2. Tap the area below the clock and pick **Budget**.
3. Choose a size, then tap **Done**.

## Renew it each week

Repeat steps 3 to 6 with the same Apple ID. If the app has already expired, this makes it open again. Don't delete it first, because that erases your budget.

## Optional: renew on the iPhone with SideStore

SideStore can renew the app without the PC. It needs a VPN that loops back to the iPhone itself, so an ordinary VPN app doesn't work. Older guides name LocalDevVPN, which left the App Store in December 2026. These steps follow [SideStore's own guide](https://github.com/SideStore/SideStore-Docs/blob/main/docs/installation/install.mdx), checked on December 30, 2026. The WireGuard method doesn't work for everyone.

1. In iloader, install **SideStore (Stable)**.
2. On the iPhone, install [WireGuard](https://apps.apple.com/app/wireguard/id1441195209). In Safari, download SideStore's [WireGuard settings file](https://github.com/SideStore/SideStore/releases/download/0.3.1/SideStore.conf). In WireGuard, tap **+ > Create from file or archive**, pick `SideStore.conf` and allow the VPN.
3. Connect to Wi-Fi, turn off any other VPN and switch on the SideStore tunnel.
4. Open SideStore and allow local network access if asked. In **Settings > User Customizations**, turn on **EMProxy (WireGuard) Server** and tap **Restart Now**.
5. Open SideStore again and sign in with the same Apple ID. In **My Apps**, tap the **7 DAYS** counter next to SideStore to test it.
6. In **My Apps**, tap **+** and pick `Budget.ipa`, over the copy already installed. Keep its app extension, which is the widget.

**"Tunnel peer IP is not yet reachable" or "DeviceEndpointNotInitialized":** SideStore isn't answering the tunnel. Fully close SideStore, reopen it with the tunnel on and try again. There is an [open bug](https://github.com/SideStore/SideStore/issues/1839) about this. If it keeps failing, renew with iloader.

## Change the app

In Budget, open **Options > Ask Claude for a change**. Type what you want, then paste it into the chat that opens. Changes to the screens arrive the next time you open the app. Changes to the app itself, such as a new widget layout, need the newer `Budget.ipa` installed over the old one.
