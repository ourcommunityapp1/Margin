#!/bin/sh
# Builds the App Store file (mobile/build/ios/ipa/Katekize.ipa) on the Mac, signed by Xcode itself. Uploads nothing.
# The archive is built unsigned, then exported for App Store Connect with -allowProvisioningUpdates, so Xcode makes the
# Apple Distribution certificate and the App Store profile in the team's account (DC2FVWP6BW). Signing the archive
# directly needs an iPhone registered to the team (Apple's rule for the development profile), which this avoids.
# Needs: Xcode signed in to the team's Apple ID. Raise the build number in mobile/pubspec.yaml before each new upload.
set -e
cd "$(dirname "$0")/../mobile"
# Analytics: pass the Mixpanel project token (Mixpanel, Project settings) as MIXPANEL_TOKEN. Never commit it. Without it
# the build sends nothing to Mixpanel, so say so loudly.
if [ -z "$MIXPANEL_TOKEN" ]; then echo "WARNING: MIXPANEL_TOKEN is not set: this build sends no analytics." >&2; fi
flutter build ipa --release --no-codesign ${MIXPANEL_TOKEN:+--dart-define=MIXPANEL_TOKEN=$MIXPANEL_TOKEN}
xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive -exportOptionsPlist ios/ExportOptions.plist -exportPath build/ios/ipa -allowProvisioningUpdates
ls -la build/ios/ipa/*.ipa
