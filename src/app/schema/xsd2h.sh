#!/bin/sh

for file in *.xsd; do
	header="#include <QByteArray>\n\nconst QByteArray ${file%%.xsd}Schema("
	body=$(sed -e 's/"/\\"/g' -e 's/^/"/g'  -e 's/$/"/g' $file)
	footer=");"
	echo "${header}${body}${footer}" > ${file%%.xsd}.h
done
