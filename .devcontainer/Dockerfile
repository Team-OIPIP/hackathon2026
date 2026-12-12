FROM mcr.microsoft.com/devcontainers/ruby:3

# Remove expired Yarn apt source that causes apt-get update to fail during feature installation
RUN rm -f /etc/apt/sources.list.d/yarn.list
