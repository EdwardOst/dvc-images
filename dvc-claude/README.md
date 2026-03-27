# dvc-claude

A devcontainer for Claude Code based on the ubuntu and git devcontainer. 

Inherits:

* Microsoft Ubuntu base image
* git devcontainer feature

Includes:

* dockerfile for Claude Code native install (no node required)
* creates a separate claude user with sudo permission which should be used as the remoteUser


Start by modifying the `dvc_claude` function in `dvc-claude.sh` to use your configuration.

You can override the following settings:

* registry (ghcr.io)
* git_user (edwardost)
* image (dvc-ubuntu)
* tag (1.0)
* git_repo (https://github.com/${git_user}/${image}.git)
* build_local (true)
* claude_user (claude)
* base_image (mcr.microsoft.com/devcontainers/base)
* base_tag (ubuntu)

Then source the functions in `dvc-claude.sh` to define bash functions to build and publish a docker image.

````bash
source dvc-claude.sh
````

IMPORTANT: The CLAUDE_PASSWORD environment variable is NOT set in the `dvc-claude.sh` script.
It will default to "claude" but it should be initialized externally.
Ideally it is set in a manner which is secure and does not compromise the value in the shell history.
It is only used by the build function, so it can be unset immediately afterwards.

````bash
# When setting the CLAUDE_PASSWORD make sure to avoid logging it in the shell history
set +o history
export CLAUDE_PASSWORD="<some-claude-password>"
set -o history
````

NOTE: This is NOT your Anthropic Claude password.  It is just a password for the a local userid "claude" defined in the container.

Now invoke the build subcommand using the dvc_claude function.
Invoking via the dvc_claude function wrapper ensures all your calls will have a consistent configuration.

````bash
dvc_claude build

unset CLAUDE_PASSWORD
````

If you do not wish to publish to a remote container registry you are done.

If you do wish to publish to a remote container registry then you need to either
log into the registry interactively with the `docker login` command,
or you can use the registry_login function.

````bash
# When setting the GH_TOKEN make sure to avoid logging it in the shell history
set +o history
export GH_TOKEN="<your-github-token>"
set -o history

dvc_claude registry_login

unset GH_TOKEN
````

NOTE: This github token is used to publish your repository to the github container registry.
As of Feb 2026 this still needs to be "classic" github token rather than their fine-grained modern access tokens.
So it may need to be different than a github token that you typically use to only access code repositories.

Now you are ready to publish the new image from your local docker repo to the remote registry.

````bash
dvc_claude publish
````
