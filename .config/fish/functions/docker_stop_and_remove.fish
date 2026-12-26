# Pass a single container name or ID to stop and remove it.
# If Docker fails to stop the container, leave it in place and report the error.
function docker_stop_and_remove --description "Stop and remove a Docker container"
    if test (count $argv) -ne 1; or test -z "$argv[1]"
        echo "Usage: docker_stop_and_remove <container>" >&2
        return 1
    end

    docker stop -- "$argv[1]" >/dev/null
    and docker rm -- "$argv[1]"
end
