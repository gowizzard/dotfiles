# Create a project in the projects directory and initialize a Git repository.
# Only run git init after successfully switching to the project directory.
function new_project --description "Create a project directory and initialize a Git repository"
    if test (count $argv) -ne 1; or test -z "$argv[1]"; or test -z "$PROJECTS_DIRECTORY"
        echo "Usage: new_project <name> (requires PROJECTS_DIRECTORY)" >&2
        return 1
    end

    set -l project "$PROJECTS_DIRECTORY/$argv[1]"
    mkdir -p "$project"
    and cd "$project"
    and git init
end
