QT += core gui xmlpatterns

greaterThan(QT_MAJOR_VERSION, 4): QT += widgets

TARGET = divast-tvd-gpu
TEMPLATE = app

include(core/core.pri)
include(schema/schema.pri)
include(ui/ui.pri)
include(../libs/libs.pri)

unix:QMAKE_CXXFLAGS += -std=c++11

INCLUDEPATH += $$PWD $$PWD/ui
