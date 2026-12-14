#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
cd "$PROJECT_ROOT"
report=""
if [[ ${1:-} == --host-report ]]; then
    report=$2
fi
run_tests() {
    printf 'Source checks\n'
    python3 Holidays/validation/validate.py Holidays/datasets/occasions.json
    python3 Tests/Compatibility/source_checks.py
    for script in scripts/*.sh; do
        if [[ $script == */device-diagnostics.sh ]]; then sh -n "$script"; else bash -n "$script"; fi
    done
    if [[ $(uname -s) == Darwin ]]; then
        mkdir -p .build
        xcrun clang -O2 -Wall -Wextra -Wno-unused-parameter -fobjc-arc -framework Foundation -framework CoreFoundation \
            -o .build/host-tests Tests/Unit/FoundationTests.m Core/Calendar/SHMCalendar.m \
            Core/Formatting/SHMFormat.m Core/Preferences/SHMPreferences.m Holidays/SHMHolidays.m
        .build/host-tests
    else
        printf 'Foundation tests require macOS. Run scripts/build-remote.sh for the compiled host suite.\n'
    fi
}
if [[ -n $report ]]; then
    {
        printf '# Automated test report\n\n```text\n'
        run_tests
        printf '```\n\nPhysical iPhone and iOS 12 simulator tests are pending. Host timings are macOS Foundation measurements.\n'
    } | tee "$report"
else
    run_tests
fi
