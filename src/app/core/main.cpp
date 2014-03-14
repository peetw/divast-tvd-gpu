#include <QApplication>

#include "ui/MainWindow.h"
#include "XMLSchemaTest.h"

int main(int argc, char *argv[])
{
    QApplication a(argc, argv);
    MainWindow w;
    w.show();

    XMLSchemaTest xml_schema_test;
    xml_schema_test.projectSchemaTest("/home/peet/workspace/xml-schema/project.xml");
    xml_schema_test.paramsSchemaTest("/home/peet/workspace/xml-schema/params.xml");

    return a.exec();
}
