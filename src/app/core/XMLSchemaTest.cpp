#include "XMLSchemaTest.h"

#include <QDebug>
#include <QUrl>
#include <QFile>
#include <QIODevice>
#include <QXmlSchema>
#include <QXmlSchemaValidator>

#include "schema/project.h"
#include "schema/params.h"

XMLSchemaTest::XMLSchemaTest()
{
}

void XMLSchemaTest::projectSchemaTest(const QString xml_instance)
{
    schemaTest(xml_instance, projectSchema);
}

void XMLSchemaTest::paramsSchemaTest(const QString xml_instance)
{
    schemaTest(xml_instance, paramsSchema);
}

void XMLSchemaTest::schemaTest(const QString xml_instance, const QByteArray schema_data)
{
    QXmlSchema schema;
    if (schema.load(schema_data)) {
        QFile xmlFile(xml_instance);
        xmlFile.open(QIODevice::ReadOnly);

        QXmlSchemaValidator validator(schema);
        if (validator.validate(&xmlFile, QUrl::fromLocalFile(xmlFile.fileName())))
            qDebug() << xmlFile.fileName() << "is valid";
        else
            qDebug() << xmlFile.fileName() << "is invalid";
    }
}
