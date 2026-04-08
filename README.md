# dvc-images

Images for use with devcontainers.  The images are built with devcontainer cli commands to allow composition of devcontainer Features into base images for faster build times.

# Usage

Invoke the `build` subcommand:

````bash
./dvci build
````

The `build` command passes any additional commandline arguments to the `devcontainer build` command:

    dvci build --no-cache

Note: you need to be logged into the target OCI registry if you wish to publish the image.

To publish the new image from your local docker repo to a remote registry:

````bash
./dvci publish
````

See the `dvci.cfg` file for configuration.

## Configuration

Image configurations can also extend the configuration
with new settings.  Extended settings must export the setting as an environment variable.

Here is a sample `dvci.cfg` for `dvc-ubuntu` image.  Note that most of the defaults are accepted
since the image specific settings are commented out.  However, the SUDO_USER setting is exported
as an environment variable.  This is necessary since the `devcontainer build` command is an
external program and will only have access to environment variables.

````sh
## defaults
# git_user can be used to login to the remote registry using dvci login command
# git_user=edwardost
# link back to the source repo
# git_repo=https://github.com/eost-dev/dvc-images.git

## base image and registry
# base_registry=mcr.microsoft.com
# base_owner=devcontainers
# base_image=base
# base_tag=noble

## target registry and image if publishing
# registry=ghcr.io
# owner=eost-dev
# this image property will default using the name of the directory from which dvci was launched
# image=${entry_dir##*/}
# tag=1.0.0

## dvc-ubuntu extension configuration
# export required
#export SUDO_USER=$USER
export SUDO_USER=
````

## OCI Registry Login

Either log into the registry interactively with the `docker login` command,
or use the registry_login function.


````bash
# When setting the GH_TOKEN make sure to avoid logging it in the shell history
set +o history
GH_TOKEN="<your-github-token>"
set -o history

dvci login

unset GH_TOKEN
````

NOTE: This github token is used to publish your repository to the github container registry.
As of Feb 2026 this still needs to be "classic" github token rather than their fine-grained modern access tokens.
So it may need to be different than a github token that you typically use to only access code repositories.

# Design

Each image has its own directory.  All scripts are consolidated in the scripts directory.  The `dvci` shell script
is the entry point.  There are symbolic links to the `dvci` script from each image directory.  In order to build or
publish and image invoke the dvci via symbolic link in the image directory.  The dvci script distinguishes between
its own script location and the entry point of the symbolic link.

Common default configurations in the `scripts/dvci.cfg` are loaded first.  Any `dvci.cfg` in the image directory are
then loaded, overriding any default configurations.

The images are built with the devcontainer CLI.

.
├── README.md
└── scripts
    ├── dvci
    ├── dvci.cfg
    ├── dvci.sh
    ├── registry-login.sh
    └── util
        ├── posix-string.sh
        ├── posix-user.sh
        ├── posix-util.sh
        └── semantic-version.sh
├── dvc-ubuntu
│   ├── README.md
│   ├── dvci -> ../scripts/dvci
│   └── dvci.cfg
├── dvc-java
│   ├── README.md
│   ├── dvci -> ../scripts/dvci
│   └── dvci.cfg
├── ...


# Reusing Scripts

The logic for the dvci script is available as shell functions in the `scripts/images/dvci.sh` script.  If you
wish to use it with other script logic just source that file along with the `scripts/util/posix-util.sh` script.

The dvci script uses function chaining to ensures all your calls have a consistent configuration.
