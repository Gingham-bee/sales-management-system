from flask import Flask, render_template, request, redirect, url_for, flash, jsonify
from db import get_db

app = Flask(__name__)
app.secret_key = "sales_secret_2025"

# ─────────────────────────────────────────────
# DASHBOARD
# ─────────────────────────────────────────────
@app.route("/")
def index():
    db = get_db()
    stats = {
        "customers": db.query("SELECT COUNT(*) AS c FROM Customers")[0]["c"],
        "products":  db.query("SELECT COUNT(*) AS c FROM Products")[0]["c"],
        "orders":    db.query("SELECT COUNT(*) AS c FROM Orders")[0]["c"],
        "revenue":   db.query(
            "SELECT COALESCE(SUM(od.Quantity*od.SalePrice),0) AS r "
            "FROM Orders o JOIN OrderDetails od ON o.OrderID=od.OrderID "
            "WHERE o.Status!='Cancelled'"
        )[0]["r"],
    }
    recent_orders = db.query(
        "SELECT o.OrderID, o.OrderDate, c.CustomerName, o.Status, "
        "COALESCE(SUM(od.Quantity*od.SalePrice),0) AS Total "
        "FROM Orders o JOIN Customers c ON o.CustomerID=c.CustomerID "
        "LEFT JOIN OrderDetails od ON o.OrderID=od.OrderID "
        "GROUP BY o.OrderID, o.OrderDate, c.CustomerName, o.Status "
        "ORDER BY o.OrderID DESC LIMIT 5"
    )
    low_stock = db.query(
        "SELECT ProductName, StockQuantity FROM Products "
        "WHERE StockQuantity < 10 ORDER BY StockQuantity"
    )
    return render_template("index.html", stats=stats,
                           recent_orders=recent_orders, low_stock=low_stock)

# ─────────────────────────────────────────────
# CUSTOMERS
# ─────────────────────────────────────────────
@app.route("/customers")
def customers():
    db = get_db()
    q = request.args.get("q", "")
    if q:
        rows = db.query(
            "SELECT * FROM Customers WHERE CustomerName LIKE %s OR PhoneNumber LIKE %s",
            (f"%{q}%", f"%{q}%")
        )
    else:
        rows = db.query("SELECT * FROM Customers ORDER BY CustomerID")
    return render_template("customers.html", customers=rows, q=q)

@app.route("/customers/add", methods=["POST"])
def add_customer():
    db = get_db()
    db.execute(
        "INSERT INTO Customers (CustomerName, Address, PhoneNumber) VALUES (%s,%s,%s)",
        (request.form["name"], request.form["address"], request.form["phone"])
    )
    flash("Đã thêm khách hàng thành công!", "success")
    return redirect(url_for("customers"))

@app.route("/customers/edit/<int:cid>", methods=["POST"])
def edit_customer(cid):
    db = get_db()
    db.execute(
        "UPDATE Customers SET CustomerName=%s, Address=%s, PhoneNumber=%s WHERE CustomerID=%s",
        (request.form["name"], request.form["address"], request.form["phone"], cid)
    )
    flash("Đã cập nhật khách hàng!", "success")
    return redirect(url_for("customers"))

@app.route("/customers/delete/<int:cid>")
def delete_customer(cid):
    db = get_db()
    db.execute("DELETE FROM Customers WHERE CustomerID=%s", (cid,))
    flash("Đã xóa khách hàng!", "warning")
    return redirect(url_for("customers"))

# ─────────────────────────────────────────────
# PRODUCTS
# ─────────────────────────────────────────────
@app.route("/products")
def products():
    db = get_db()
    q = request.args.get("q", "")
    if q:
        rows = db.query("SELECT * FROM Products WHERE ProductName LIKE %s", (f"%{q}%",))
    else:
        rows = db.query("SELECT * FROM Products ORDER BY ProductID")
    return render_template("products.html", products=rows, q=q)

@app.route("/products/add", methods=["POST"])
def add_product():
    db = get_db()
    db.execute(
        "INSERT INTO Products (ProductName, Price, StockQuantity) VALUES (%s,%s,%s)",
        (request.form["name"], request.form["price"], request.form["stock"])
    )
    flash("Đã thêm sản phẩm!", "success")
    return redirect(url_for("products"))

@app.route("/products/edit/<int:pid>", methods=["POST"])
def edit_product(pid):
    db = get_db()
    db.execute(
        "UPDATE Products SET ProductName=%s, Price=%s, StockQuantity=%s WHERE ProductID=%s",
        (request.form["name"], request.form["price"], request.form["stock"], pid)
    )
    flash("Đã cập nhật sản phẩm!", "success")
    return redirect(url_for("products"))

@app.route("/products/delete/<int:pid>")
def delete_product(pid):
    db = get_db()
    db.execute("DELETE FROM Products WHERE ProductID=%s", (pid,))
    flash("Đã xóa sản phẩm!", "warning")
    return redirect(url_for("products"))

# ─────────────────────────────────────────────
# ORDERS
# ─────────────────────────────────────────────
@app.route("/orders")
def orders():
    db = get_db()
    rows = db.query(
        "SELECT o.OrderID, o.OrderDate, c.CustomerName, e.EmployeeName, o.Status, "
        "COALESCE(SUM(od.Quantity*od.SalePrice),0) AS Total "
        "FROM Orders o JOIN Customers c ON o.CustomerID=c.CustomerID "
        "LEFT JOIN Employees e ON o.EmployeeID=e.EmployeeID "
        "LEFT JOIN OrderDetails od ON o.OrderID=od.OrderID "
        "GROUP BY o.OrderID, o.OrderDate, c.CustomerName, e.EmployeeName, o.Status "
        "ORDER BY o.OrderID DESC"
    )
    customers = db.query("SELECT CustomerID, CustomerName FROM Customers")
    employees = db.query("SELECT EmployeeID, EmployeeName FROM Employees")
    return render_template("orders.html", orders=rows,
                           customers=customers, employees=employees)

@app.route("/orders/<int:oid>")
def order_detail(oid):
    db = get_db()
    order = db.query(
        "SELECT o.*, c.CustomerName, c.PhoneNumber, e.EmployeeName "
        "FROM Orders o JOIN Customers c ON o.CustomerID=c.CustomerID "
        "LEFT JOIN Employees e ON o.EmployeeID=e.EmployeeID "
        "WHERE o.OrderID=%s", (oid,)
    )
    if not order:
        flash("Đơn hàng không tồn tại!", "danger")
        return redirect(url_for("orders"))
    details = db.query(
        "SELECT od.*, p.ProductName FROM OrderDetails od "
        "JOIN Products p ON od.ProductID=p.ProductID WHERE od.OrderID=%s", (oid,)
    )
    products = db.query("SELECT ProductID, ProductName, Price, StockQuantity FROM Products")
    total = sum(float(d["Quantity"]) * float(d["SalePrice"]) for d in details)
    return render_template("order_detail.html", order=order[0],
                           details=details, products=products, total=total)

@app.route("/orders/add", methods=["POST"])
def add_order():
    db = get_db()
    eid = request.form.get("employee_id") or None
    db.execute(
        "INSERT INTO Orders (CustomerID, EmployeeID, OrderDate, Status) VALUES (%s,%s,CURDATE(),'Pending')",
        (request.form["customer_id"], eid)
    )
    flash("Đã tạo đơn hàng mới!", "success")
    return redirect(url_for("orders"))

@app.route("/orders/<int:oid>/add_item", methods=["POST"])
def add_order_item(oid):
    db = get_db()
    pid = int(request.form["product_id"])
    qty = int(request.form["quantity"])
    product = db.query("SELECT Price, StockQuantity FROM Products WHERE ProductID=%s", (pid,))
    if not product or product[0]["StockQuantity"] < qty:
        flash("Không đủ tồn kho!", "danger")
        return redirect(url_for("order_detail", oid=oid))
    db.execute(
        "INSERT INTO OrderDetails (OrderID, ProductID, Quantity, SalePrice) VALUES (%s,%s,%s,%s)",
        (oid, pid, qty, product[0]["Price"])
    )
    db.execute("UPDATE Products SET StockQuantity=StockQuantity-%s WHERE ProductID=%s", (qty, pid))
    flash("Đã thêm sản phẩm vào đơn!", "success")
    return redirect(url_for("order_detail", oid=oid))

@app.route("/orders/<int:oid>/status", methods=["POST"])
def update_order_status(oid):
    db = get_db()
    new_status = request.form["status"]
    old = db.query("SELECT Status FROM Orders WHERE OrderID=%s", (oid,))
    if old and old[0]["Status"] != "Cancelled" and new_status == "Cancelled":
        db.execute(
            "UPDATE Products p JOIN OrderDetails od ON p.ProductID=od.ProductID "
            "SET p.StockQuantity=p.StockQuantity+od.Quantity WHERE od.OrderID=%s", (oid,)
        )
    db.execute("UPDATE Orders SET Status=%s WHERE OrderID=%s", (new_status, oid))
    flash(f"Đã cập nhật trạng thái → {new_status}", "success")
    return redirect(url_for("order_detail", oid=oid))

@app.route("/orders/<int:oid>/delete_item/<int:did>")
def delete_order_item(oid, did):
    db = get_db()
    item = db.query("SELECT ProductID, Quantity FROM OrderDetails WHERE OrderDetailID=%s", (did,))
    if item:
        db.execute("UPDATE Products SET StockQuantity=StockQuantity+%s WHERE ProductID=%s",
                   (item[0]["Quantity"], item[0]["ProductID"]))
    db.execute("DELETE FROM OrderDetails WHERE OrderDetailID=%s", (did,))
    flash("Đã xóa sản phẩm khỏi đơn!", "warning")
    return redirect(url_for("order_detail", oid=oid))

# ─────────────────────────────────────────────
# EMPLOYEES
# ─────────────────────────────────────────────
@app.route("/employees")
def employees():
    db = get_db()
    rows = db.query("SELECT * FROM Employees ORDER BY EmployeeID")
    return render_template("employees.html", employees=rows)

@app.route("/employees/add", methods=["POST"])
def add_employee():
    db = get_db()
    db.execute("INSERT INTO Employees (EmployeeName, JobTitle) VALUES (%s,%s)",
               (request.form["name"], request.form["job_title"]))
    flash("Đã thêm nhân viên!", "success")
    return redirect(url_for("employees"))

@app.route("/employees/edit/<int:eid>", methods=["POST"])
def edit_employee(eid):
    db = get_db()
    db.execute("UPDATE Employees SET EmployeeName=%s, JobTitle=%s WHERE EmployeeID=%s",
               (request.form["name"], request.form["job_title"], eid))
    flash("Đã cập nhật nhân viên!", "success")
    return redirect(url_for("employees"))

@app.route("/employees/delete/<int:eid>")
def delete_employee(eid):
    db = get_db()
    db.execute("DELETE FROM Employees WHERE EmployeeID=%s", (eid,))
    flash("Đã xóa nhân viên!", "warning")
    return redirect(url_for("employees"))

# ─────────────────────────────────────────────
# REPORTS
# ─────────────────────────────────────────────
@app.route("/reports")
def reports():
    db = get_db()
    sales = db.query("SELECT * FROM vw_SalesReport ORDER BY OrderDate DESC")
    top_products = db.query("SELECT * FROM vw_TopSellingProducts LIMIT 5")
    inventory = db.query("SELECT * FROM vw_InventoryStatus ORDER BY StockQuantity")

    # Doanh thu 7 ngày gần nhất (cho chart)
    chart_data = db.query(
        "SELECT DATE_FORMAT(o.OrderDate,'%d/%m') AS day, "
        "COALESCE(SUM(od.Quantity*od.SalePrice),0) AS revenue "
        "FROM Orders o JOIN OrderDetails od ON o.OrderID=od.OrderID "
        "WHERE o.OrderDate >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) AND o.Status!='Cancelled' "
        "GROUP BY o.OrderDate ORDER BY o.OrderDate"
    )
    return render_template("reports.html", sales=sales,
                           top_products=top_products, inventory=inventory,
                           chart_data=chart_data)

if __name__ == "__main__":
    app.run(debug=True)
