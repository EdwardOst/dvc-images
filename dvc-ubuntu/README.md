# dvc-ubuntu

A baseline devcontainer using ubuntu which can be used by other devcontainers or even regular docker images.

Inherits:

* Microsoft Ubuntu devcontainer


Includes:

* creates a separate admin user with sudo permission which can be used as the containerUser or remoteUser.

# Build Instructions

Start by modifying the `dvc_ubuntu` function in `dvc-ubuntu.sh` to match your configuration.  

You can override the following settings when creating the devcontainer image:

* registry (ghcr.io)
* git_user (edwardost)
* image (dvc-ubuntu)
* tag (1.0)
* git_repo (https://github.com/${git_user}/${image}.git)
* build_local (true)
* admin_user (admin)
* base_image (mcr.microsoft.com/devcontainers/base)
* base_tag (ubuntu)

Then source the `dvc-ubuntu.sh` script to define bash functions to build and publish a docker image.

````bash
source dvc-ubuntu.sh
````

IMPORTANT: The ADMIN_PASSWORD environment variable is NOT set in the `dvc-ubuntu.sh` script.
It will default to "admin" but it should be initialized externally.
Ideally it is set in a manner which is secure and does not compromise the value in the shell history.
It is only used by the build function, so it can be unset immediately afterwards.

````bash
# When setting the ADMIN_PASSWORD make sure to avoid logging it in the shell history
set +o history
export ADMIN_PASSWORD="<your-password>"
set -o history
````

Now invoke the build subcommand using the dvc_ubuntu function.
Invoking via the dvc_ubuntu function wrapper ensures all your calls will have a consistent configuration.

````bash
dvc_ubuntu build

unset ADMIN_PASSWORD
````

If you do not wish to publish to a remote container registry you are done.

If you do wish to publish to a remote container registry then you need to either
log into the registry interactively with the `docker login` command,
or you can use the registry_login function.

````bash
# When setting the GH_TOKEN make sure to avoid logging it in the shell history
set +o history
GH_TOKEN="<your-github-token>"
set -o history

dvc_ubuntu registry_login

unset GH_TOKEN
````

NOTE: This github token is used to publish your repository to the github container registry.
As of Feb 2026 this still needs to be "classic" github token rather than their fine-grained modern access tokens.
So it may need to be different than a github token that you typically use to only access code repositories.

Now you are ready to publish the new image from your local docker repo to the remote registry.

````bash
dvc_ubuntu publish
````
