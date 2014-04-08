SOURCES += \
    core/main.cpp \
    core/XMLSchemaTest.cpp \
    core/OpenCL.cpp \
    core/FileIO.cpp

HEADERS += \
    core/XMLSchemaTest.h \
    core/OpenCL.h \
    core/FileIO.h

unix:INCLUDEPATH += /opt/AMDAPP/include
win32:INCLUDEPATH += "C:\Program Files (x86)\AMD APP SDK\2.9\include"

unix:LIBS += -L/opt/AMDAPP/lib -lOpenCL

win32-msvc*:contains(QMAKE_TARGET.arch, x86_64) {
    LIBS += -L"C:\Program Files (x86)\AMD APP SDK\2.9\lib\x86_64" -lOpenCL
} else:win32 {
    LIBS += -L"C:\Program Files (x86)\AMD APP SDK\2.9\lib\x86" -lOpenCL
}
