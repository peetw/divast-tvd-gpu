#include "MainWindow.h"
#include "ui_MainWindow.h"

#include <QApplication>

#include "core/OpenCL.h"
#include "HardwareTab.h"
#include "OverviewTab.h"
#include "ParamsTab.h"
#include "InitialValuesTab.h"
#include "Plot.h"

MainWindow::MainWindow(QWidget *parent) :
    QMainWindow(parent),
    ui(new Ui::MainWindow),
    opencl(new OpenCL)
{
    ui->setupUi(this);

    // Add tabs
    ui->tabWidget->addTab(new OverviewTab, "Overview");
    ui->tabWidget->addTab(new HardwareTab(opencl), "Hardware");
    ui->tabWidget->addTab(new ParamsTab, "Simulation Parameters");
    ui->tabWidget->addTab(new InitialValuesTab, "Initial Values");
    ui->tabWidget->addTab(new Plot, "Plot test");
}

MainWindow::~MainWindow()
{
    delete ui;
    delete opencl;
}

void MainWindow::on_actionQuit_triggered()
{
    QApplication::quit();
}
