#ifndef INITIALVALUESTAB_H
#define INITIALVALUESTAB_H

#include <QWidget>

namespace Ui {
    class InitialValuesTab;
}

class InitialValuesTab : public QWidget
{
    Q_OBJECT

public:
    explicit InitialValuesTab(QWidget *parent = 0);
    ~InitialValuesTab();

private:
    Ui::InitialValuesTab *ui;
};

#endif // INITIALVALUESTAB_H
