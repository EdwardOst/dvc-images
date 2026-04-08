# dvc-ubuntu

A baseline devcontainer using ubuntu which can be used by other devcontainers or even regular docker images.

Inherits from Microsoft Ubuntu devcontainer base image `mcr.microsoft.com/devcontainers/base:ubuntu`

Creates an additional user with sudo permission which can be used as the containerUser or remoteUser.
By default this user is the same as the user building the image or running the devcontainer.



See the `dvci.cfg` file for configuration.
