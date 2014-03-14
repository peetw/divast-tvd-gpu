#ifndef XMLSCHEMATEST_H
#define XMLSCHEMATEST_H

#include <QString>
#include <QByteArray>

class XMLSchemaTest
{
public:
    XMLSchemaTest();
    void projectSchemaTest(const QString xml_instance);
    void paramsSchemaTest(const QString xml_instance);
private:
    void schemaTest(const QString xml_instance, const QByteArray schema_data);
};

#endif // XMLSCHEMATEST_H
