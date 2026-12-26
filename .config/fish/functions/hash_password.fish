# Run hash_password without arguments to keep the password out of the shell history.
# htpasswd reads it from stdin (-i) and prints the bcrypt entry (-B) without a file (-n).
function hash_password --description "Hash a password with bcrypt"
    set -l plaintext "$argv[1]"
    if not set -q argv[1]; and isatty stdin
        read --silent --prompt-str 'Password: ' plaintext
        or return 1
    end

    if set -q argv[2]; or test -z "$plaintext"; or string match -qr '[\r\n]' -- "$plaintext"
        echo "Usage: hash_password [password]" >&2
        return 1
    end

    set -l result (printf '%s\n' "$plaintext" | htpasswd -niB user)
    or return
    string replace -r '^user:' '' -- "$result[1]"
end
