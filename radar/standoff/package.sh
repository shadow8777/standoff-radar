#!/bin/bash
# Package build/Injector into a sideloadable .ipa (unsigned -> ldid signed).
# Run after build.sh on macOS.
set -euo pipefail
cd "$(dirname "$0")"
BUILD="build"
APP="$BUILD/Injector.app"
IPA="$BUILD/Injector.ipa"

rm -rf "$APP" "$IPA"
mkdir -p "$APP"

# Binary
cp "$BUILD/Injector" "$APP/Injector"

# Info.plist — minimal app that runs the Terminus injector on launch.
cat > "$APP/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key>
	<string>Injector</string>
	<key>CFBundleIdentifier</key>
	<string>com.notrack.standoff.injector</string>
	<key>CFBundleName</key>
	<string>Injector</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>MinimumOSVersion</key>
	<string>12.0</string>
	<key>LSRequiresIPhoneOS</key>
	<true/>
	<key>UILaunchStoryboardName</key>
	<string>LaunchScreen</string>
	<key>UIDeviceFamily</key>
	<array>
		<integer>1</integer>
		<integer>2</integer>
	</array>
</dict>
</plist>
PLIST

# Entitlements (needed for dlopen / RemoteCall on a real device).
cat > "$BUILD/entitlements.plist" <<'ENT'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.notrack.standoff</string>
	</array>
	<key>platform-application</key>
	<true/>
	<key>task-forPid-allow</key>
	<true/>
</dict>
</plist>
ENT

# Sign (ldid, no Apple cert needed for sideloading with AltStore / SideStore).
ldid -S"$BUILD/entitlements.plist" "$APP/Injector"

# Zip into an .ipa
cd "$BUILD"
zip -qry Injector.ipa Payload/Injector.app 2>/dev/null || {
	mkdir -p Payload
	mv Injector.app Payload/
	zip -qry Injector.ipa Payload
	rm -rf Payload
}

echo "==> DONE: $IPA"
ls -lh "$IPA"