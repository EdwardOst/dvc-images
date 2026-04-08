# dvc-kaoto

A devcontainer for Kaoto.

Inherits from:

* ghcr.io/edwardost/dvc-camel


Adds

*  uses quay.io/kaotoio/kaoto-app:main as base image

Start by modifying the `dvc_kaoto` function in `dvc-kaoto.sh` to match your configuration.

You can override the following settings:

* git_user (edwardost)
* registry (ghcr.io)
* owern (eost-dev)
* image (dvc-kaoto)
* tag (1.0)
* git_repo (https://github.com/${git_user}/${image}.git)
* build_local (true)
* base_registry (ghcr.io)
* base_owner (eost-dev)
* base_image (dvc-camel-jbang)
* base_tag (1.0)
* jdkDistro (zulu)
* jdkVersion (latest)
* installMaven (true)
* mavenVersion (latest)

Then source the `dvc-kaoto.sh` script to define bash functions to build and publish a docker image.

````bash
source dvc-kaoto.sh
````

Now invoke the build subcommand using the dvc_kaoto function.
Invoking via the dvc_kaoto function wrapper ensures all your calls will have a consistent configuration.

````bash
dvc_kaoto build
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

dvc_camel registry_login

unset GH_TOKEN
````

NOTE: This github token is used to publish your repository to the github container registry.
As of Feb 2026 this still needs to be "classic" github token rather than their fine-grained modern access tokens.
So it may need to be different than a github token that you typically use to only access code repositories.

Now you are ready to publish the new image from your local docker repo to the remote registry.

````bash
dvc_kaoto publish
````
