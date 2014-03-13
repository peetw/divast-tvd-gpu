#ifndef MYQTIMEEDIT_H
#define MYQTIMEEDIT_H

#include <QTimeEdit>

class MyQTimeEdit : public QTimeEdit
{
    Q_OBJECT

public:
    explicit MyQTimeEdit(QWidget *parent = 0);
    ~MyQTimeEdit();

private:
};

#endif // MYQTIMEEDIT_H
