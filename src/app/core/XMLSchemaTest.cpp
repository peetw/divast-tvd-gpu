#include "XMLSchemaTest.h"

#include <QDebug>
#include <QUrl>
#include <QFile>
#include <QIODevice>
#include <QXmlSchema>
#include <QXmlSchemaValidator>


XMLSchemaTest::XMLSchemaTest(QString XMLDir, QString XMLSchema, QString XMLInstance)
{
    QFile schemaFile(XMLDir + XMLSchema);
    schemaFile.open(QIODevice::ReadOnly);

    QXmlSchema schema;
    if (schema.load(&schemaFile, QUrl::fromLocalFile(schemaFile.fileName()))) {
        QFile xmlFile(XMLDir + XMLInstance);
        xmlFile.open(QIODevice::ReadOnly);

        QXmlSchemaValidator validator(schema);
        if (validator.validate(&xmlFile, QUrl::fromLocalFile(xmlFile.fileName())))
            qDebug() << xmlFile.fileName() << "is valid";
        else
            qDebug() << xmlFile.fileName() << "is invalid";
    }
}
