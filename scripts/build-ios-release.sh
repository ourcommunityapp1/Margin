#!/bin/sh
# Builds the App Store file (mobile/build/ios/ipa/Katekize.ipa) on the Mac, signed by Xcode itself. Uploads nothing.
# The archive is built unsigned, then exported for App Store Connect with -allowProvisioningUpdates, so Xcode makes the
# Apple Distribution certificate and the App Store profile in the team's account (DC2FVWP6BW). Signing the archive
# directly needs an iPhone registered to the team (Apple's rule for the development profile), which this avoids.
# Needs: Xcode signed in to the team's Apple ID. Raise the build number in mobile/pubspec.yaml before each new upload.
set -e
cd "$(dirname "$0")/../mobile"
flutter build ipa --release --no-codesign
xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive -exportOptionsPlist ios/ExportOptions.plist -exportPath build/ios/ipa -allowProvisioningUpdates
ls -la build/ios/ipa/*.ipa
