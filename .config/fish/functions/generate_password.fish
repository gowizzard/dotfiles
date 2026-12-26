# Generate a random password of a given length. If no length is given, the default is 64.
# OpenSSL wraps long base64 output across lines. Join them before trimming to the requested length.
function generate_password --description "Generate a random password (default 64 characters)"
    set -l len 64
    if set -q argv[1]
        set len $argv[1]
    end

    if set -q argv[2]; or not string match -qr '^[1-9][0-9]{0,3}$' -- "$len"; or test "$len" -gt 4096
        echo "Usage: generate_password [length from 1 to 4096]" >&2
        return 1
    end

    # Generate enough complete base64 characters to avoid padding.
    set -l bytes (math -s0 "($len * 3 / 4) + 1")
    set -l encoded (openssl rand -base64 $bytes)
    or return
    set -l value
    if set -q encoded[1]
        set value (string join '' $encoded | string sub -l $len)
    end
    if not string match -qr "^[A-Za-z0-9+/]{$len}\$" -- "$value"
        echo "OpenSSL returned too few valid base64 characters." >&2
        return 1
    end
    printf '%s\n' "$value"
end
