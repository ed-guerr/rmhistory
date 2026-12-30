# Alpine's abuild makes the .apk packages that vellum installs; rcc compiles
# the History app's QML into the resources.rcc file AppLoad loads.
FROM alpine:3.21
RUN apk add --no-cache alpine-sdk qt6-qtbase-dev python3 \
	&& ln -s /usr/lib/qt6/libexec/rcc /usr/local/bin/rcc
