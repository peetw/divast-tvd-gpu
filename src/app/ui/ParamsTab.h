#ifndef PARAMSTAB_H
#define PARAMSTAB_H

#include <QWidget>

namespace Ui {
    class ParamsTab;
}

class ParamsTab : public QWidget
{
    Q_OBJECT

public:
    explicit ParamsTab(QWidget *parent = 0);
    ~ParamsTab();

private slots:
    void on_solutionScheme_currentIndexChanged(const int idx);
    void on_bedRoughness_currentIndexChanged(const int idx);
    void on_eddyViscosity_currentIndexChanged(const int idx);
    void on_timeStepScheme_currentIndexChanged(const int idx);

private:
    Ui::ParamsTab *ui;
};

#endif // PARAMSTAB_H
