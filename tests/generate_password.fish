# Run from the repository root with: fish -N tests/generate_password.fish
source .config/fish/functions/generate_password.fish
or exit 1

function check_length --argument-names expected
    set -l value (generate_password $argv[2..])
    or exit 1
    if test (count $value) -ne 1; or test (string length -- "$value") -ne $expected; or string match -q '*=*' -- "$value"
        echo "Expected $expected characters without base64 padding" >&2
        exit 1
    end
end

function expect_failure
    set -l value (generate_password $argv 2>/dev/null)
    if test $status -eq 0; or set -q value[1]
        echo "Expected failure without output for generate_password $argv" >&2
        exit 1
    end
end

check_length 64
for len in 1 2 3 15 64 65 4096
    check_length $len $len
end
for invalid in 0 -1 1.5 abc 4097
    expect_failure $invalid
end
expect_failure 15 16

# Simulate incomplete output and a failed command without changing the system.
function openssl
    echo YQ==
end
expect_failure 3
expect_failure 15

function openssl
    return 1
end
expect_failure 15
