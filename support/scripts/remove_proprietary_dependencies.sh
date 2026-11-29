#!/bin/sh

# This script removes proprietary dependencies from the project.

cd app

REGEX_A="s/\/\/ \[FOSS_REMOVE_START\]/\/*/"
REGEX_B="s/\/\/ \[FOSS_REMOVE_END\]/\*\//"

# Portable in-place editing: GNU sed takes the expression right after -i,
# while BSD sed (macOS) expects the backup extension first.
sedit() {
  if sed --version >/dev/null 2>&1; then
    sed -i "$@"
  else
    expr=$1
    shift
    sed -i '' -e "$expr" "$@"
  fi
}

# Remove lines from pubspec.yaml
sedit '/# \[FOSS_REMOVE\]/d' pubspec.yaml

# Comment out parts in Dart files
sedit "$REGEX_A" lib/config/init.dart
sedit "$REGEX_B" lib/config/init.dart

sedit "$REGEX_A" lib/pages/donation/donation_page.dart
sedit "$REGEX_B" lib/pages/donation/donation_page.dart

sedit "$REGEX_A" lib/pages/donation/donation_page_vm.dart
sedit "$REGEX_B" lib/pages/donation/donation_page_vm.dart

# Remove files completely
rm lib/provider/purchase_provider.dart

# Refer to donationPageNoopVmProvider instead of donationPageVmProvider
sedit 's/donationPageVmProvider/donationPageNoopVmProvider/g' lib/pages/donation/donation_page.dart

cd ..
echo "Proprietary dependencies removed."
