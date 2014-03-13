#ifndef OVERVIEWTAB_H
#define OVERVIEWTAB_H

#include <QWidget>

namespace Ui {
    class OverviewTab;
}

class OverviewTab : public QWidget
{
    Q_OBJECT

public:
    explicit OverviewTab(QWidget *parent = 0);
    ~OverviewTab();

private:
    Ui::OverviewTab *ui;
};

#endif // OVERVIEWTAB_H
