# Releases and automatic updates

DockPlus updates itself with [Sparkle](https://sparkle-project.org). Installed apps read
`https://github.com/manusiakemos/DockPlus/releases/latest/download/appcast.xml` at launch and once
a day. The *Release* workflow builds the DMG and `appcast.xml`, checks them, and publishes them
together, so installed apps never see a half-finished release. A published version is never
overwritten.

## Release a new version

1. Bump `MARKETING_VERSION` in `Version.xcconfig` and merge to `main`.
2. Run the *Release* workflow from `main`:

   ```sh
   gh workflow run release.yml --ref main -f macos_unsigned=true
   ```

   Leave out `macos_unsigned` once the Apple secrets below exist. Pushing a `v<version>` tag also
   starts a release, but only a notarized one.

## Update signing key

Sparkle only installs an update signed with the private key that matches `SUPublicEDKey` in
`Info.plist`. The key is in the `SPARKLE_PRIVATE_KEY` repository secret and in the login keychain
of the Mac that created it, under the account `DockPlus`.

**Keep a backup in a password manager.** GitHub does not show secrets again. Without the key,
installed apps cannot be updated and every user has to reinstall by hand. To export it, use
`generate_keys` from the [Sparkle release](https://github.com/sparkle-project/Sparkle/releases):

```sh
./bin/generate_keys --account DockPlus -x dockplus-sparkle.key
```

## Signing and notarization

Without an Apple Developer ID certificate the app is signed ad-hoc. macOS blocks the first launch
until the user clicks **Open Anyway** in *System Settings > Privacy & Security*. Updates are still
verified with the key above.

To notarize releases, create a **Developer ID Application** certificate, export it as `.p12`, and
add these secrets:

```sh
base64 -i developer-id.p12 | gh secret set APPLE_CERTIFICATE
gh secret set APPLE_CERTIFICATE_PASSWORD
gh secret set APPLE_SIGNING_IDENTITY --body "Developer ID Application: <Name> (<TEAM_ID>)"
gh secret set APPLE_ID
gh secret set APPLE_PASSWORD   # app-specific password from account.apple.com
gh secret set APPLE_TEAM_ID
```

The hardened runtime is only enabled for Developer ID builds. Its library validation would stop an
ad-hoc signed app from loading Sparkle.
