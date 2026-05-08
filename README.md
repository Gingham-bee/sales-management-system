1. Download all the files, and create a folder like this:
project03\
    ├── sales_management.sql
    ├── section9_10_backup_optimize.sql
    └── sales_app\
        ├── app.py
        ├── db.py
        └── templates\
            ├── base.html
            ├── index.html
            ├── customers.html
            ├── products.html
            ├── orders.html
            ├── order_detail.html
            ├── employees.html
            └── reports.html

2. Load sales_management.sql then section9_10_backup_optimize.sql on MySQL Workbench

3. Open db.py, find line:
        "user":     "root",
        "password": "your_password",
And change your username and password according to your MySQL account.


4. Once you have the folder ready, navigate to the sales_app subfolder, type cmd in the address bar, type "py app.py" in the pop-up bash to open the website
