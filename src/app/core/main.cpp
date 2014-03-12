#include <QApplication>

#include "ui/MainWindow.h"
#include "XMLSchemaTest.h"

int main(int argc, char *argv[])
{
    QApplication a(argc, argv);
    MainWindow w;
    w.show();

//    XMLSchemaTest xml_schema_test("/home/peet/workspace/xml-schema/", "params.xsd", "params.xml");

    return a.exec();
}
