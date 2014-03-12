#ifndef MAINWINDOW_H
#define MAINWINDOW_H

#include <QMainWindow>

// Forward declarations
class OpenCL;

// Namespaces
namespace Ui {
class MainWindow;
}

// Class declaration
class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    explicit MainWindow(QWidget *parent = 0);
    ~MainWindow();

private slots:
    void on_actionQuit_triggered();

private:
    Ui::MainWindow *ui;
    OpenCL *opencl;
};

#endif // MAINWINDOW_H
