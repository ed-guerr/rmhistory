# Alpine's abuild makes the .apk packages that vellum installs; rcc compiles
# the History app's QML into the resources.rcc file AppLoad loads; qmllint
# catches QML syntax errors before anything reaches the tablet.
FROM alpine:3.21
RUN apk add --no-cache alpine-sdk qt6-qtbase-dev qt6-qtdeclarative-dev python3 \
	&& ln -s /usr/lib/qt6/libexec/rcc /usr/local/bin/rcc \
	&& ln -s /usr/lib/qt6/bin/qmllint /usr/local/bin/qmllint
