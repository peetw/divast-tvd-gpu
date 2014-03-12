#
# Example project that uses QCustomPlot as a shared library
#
# The compiled shared library file(s) must be in the project directory.
# On Unix, set LD_LIBRARY_PATH to "." before launching the compiled application
# unless the library files are installed in one of the library locations (e.g. /usr/lib)
#
# Note that the qcustomplot.h header should not be added to the project file in the
# HEADERS variable, but only included in your source files with #include.
#

QT += core gui
greaterThan(QT_MAJOR_VERSION, 4): QT += widgets printsupport

# Tell the qcustomplot header that it will be used as library:
DEFINES += QCUSTOMPLOT_USE_LIBRARY

# Link with debug version of qcustomplot if compiling in debug mode, else with release library:
CONFIG(debug, release|debug) {
  win32:QCPLIB = qcustomplotd1
  else: QCPLIB = qcustomplotd
} else {
  win32:QCPLIB = qcustomplot1
  else: QCPLIB = qcustomplot
}

win32:CONFIG(release, debug|release): LIBS += -L$$OUT_PWD/../libs/qcustomplot/release/ -l$$QCPLIB
else:win32:CONFIG(debug, debug|release): LIBS += -L$$OUT_PWD/../libs/qcustomplot/debug/ -l$$QCPLIB
else:unix: LIBS += -L$$OUT_PWD/../libs/qcustomplot/ -l$$QCPLIB

INCLUDEPATH += $$PWD

# Don't use QMAKE_RPATHDIR since that expands $ORIGIN
unix:!macx:QMAKE_LFLAGS += '-Wl,-rpath,\'\$$ORIGIN/../libs/qcustomplot\''
