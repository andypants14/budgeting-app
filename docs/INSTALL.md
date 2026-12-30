# Install Budget from a Windows PC

You need the PC once. This is free and uses [SideStore](https://github.com/SideStore/SideStore), which installs the app with your own Apple ID and then runs on the iPhone by itself.

**The catch:** with a free Apple ID, Apple makes the app expire after 7 days. SideStore can renew it on the iPhone, without the PC. If it expires, open SideStore and refresh it. Your budget is kept as long as you don't delete the app.

SideStore and iloader are community projects, not made by Apple or by Claude, and they ask for your Apple ID to sign the app. If you'd rather not use your main Apple ID, make a second free one for this. Never type the password into a chat.

## Set up SideStore (once, with the PC)

1. On the PC, install iTunes.
2. Download iloader for Windows from [iloader.app](https://iloader.app) or its [GitHub releases](https://github.com/nab138/iloader/releases). Those are its only official sources.
3. On the iPhone, install [WireGuard](https://apps.apple.com/app/wireguard/id1441195209) from the App Store. In Safari, download SideStore's [WireGuard settings file](https://github.com/SideStore/SideStore/releases/download/0.3.1/SideStore.conf). In WireGuard, tap **+ > Create from file or archive**, pick `SideStore.conf` and allow the VPN.
4. Connect the iPhone by cable, unlock it and tap **Trust** if asked.
5. Open iloader, sign in with the Apple ID and choose to install SideStore.
6. On the iPhone, open **Settings > General > VPN & Device Management**, tap the Apple ID and trust it.
7. Open **Settings > Privacy & Security > Developer Mode**, turn it on and restart when asked.
8. Connect to Wi-Fi, turn off any other VPN, and switch on the SideStore tunnel in WireGuard.
9. Open SideStore and allow local network access if asked. In **Settings > User Customizations**, turn on **EMProxy (WireGuard) Server** and tap **Restart Now**.
10. Open SideStore again and sign in with the same Apple ID. In **My Apps**, tap the **7 DAYS** counter next to SideStore. If that works, setup is done.

You can put the PC away now.

## Install the app (on the iPhone)

1. In Safari, open the [latest release](https://github.com/andypants14/budgeting-app/releases/latest) and download **Budget.ipa**.
2. With Wi-Fi and the WireGuard tunnel on, open SideStore, go to **My Apps**, tap **+** and pick Budget.ipa.
3. If SideStore asks about app extensions, **keep** them. The lock screen widget is one.
4. Open Budget and set your monthly limit.

## Add the widget

1. Touch and hold the lock screen, then tap **Customize > Lock Screen**.
2. Tap the area below the clock and pick **Budget**.
3. Choose a size, then tap **Done**.

## Keep it working

At least once a week, connect to Wi-Fi, switch on the WireGuard tunnel, open SideStore and refresh your apps. SideStore also tries to do this in the background.

## If SideStore says the VPN isn't connected

SideStore needs a VPN that loops back to the iPhone itself, so an ordinary VPN app doesn't work. Older guides name LocalDevVPN, which left the App Store in December 2026. If you already have it, you can use it instead of WireGuard and leave the EMProxy setting off.

1. Check that Wi-Fi is on, the WireGuard tunnel is on, and every other VPN or ad blocker is off.
2. Check that **EMProxy (WireGuard) Server** is still on in SideStore, then close SideStore and open it again.
3. Switch the WireGuard tunnel off and on.
4. Use iloader on the PC to replace SideStore's pairing file.

If it still fails, use [AltStore](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows) instead. It doesn't need a VPN, but the PC has to be on the same Wi-Fi with AltServer running for the weekly renewal.

These steps follow [SideStore's own guide](https://github.com/SideStore/SideStore-Docs/blob/main/docs/installation/install.mdx), checked on December 30, 2026.

## Change the app

In Budget, open **Options > Ask Claude for a change**. Type what you want, then paste it into the chat that opens. Changes to the screens arrive the next time you open the app. Changes to the app itself, such as a new widget layout, need the newer Budget.ipa installed over the old one, which you can do on the iPhone. Don't delete the app first, because that erases your budget.
