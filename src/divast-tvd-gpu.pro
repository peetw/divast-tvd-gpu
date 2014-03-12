#-------------------------------------------------
#
# Project created by QtCreator 2014-02-23T17:56:02
#
#-------------------------------------------------

!greaterThan(QT_MAJOR_VERSION, 4) {
    message("Cannot build qt-test with Qt version $${QT_VERSION}.")
    error("Use at least Qt 5.0.0.")
}

TEMPLATE = subdirs
CONFIG += ordered

SUBDIRS = libs app
