build="$PWD/.build-local"
mkdir -p "$build/modules"
sdk="${SDKROOT:-$(xcrun --show-sdk-path)}"
# Some Command Line Tools installs still select a beta SDK for a release compiler.
if [[ "$(swiftc --version)" == *"Swift version 6.3"* && "$sdk" == *"MacOSX27"* && -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ]]; then
    sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
fi
export SDKROOT="$sdk"
opts=(-sdk "$sdk" -module-cache-path "${MACTUBE_MODULE_CACHE:-$build/modules}" -swift-version 5)
