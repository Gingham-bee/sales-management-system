import mysql.connector
from mysql.connector import Error

DB_CONFIG = {
    "host":     "localhost",
    "port":     3306,
    "database": "SalesManagement",
    "user":     "root",
    "password": "monalisamasterpiece",
    "charset":  "utf8mb4",
}

class Database:
    def __init__(self):
        self.conn = mysql.connector.connect(**DB_CONFIG)

    def query(self, sql, params=()):
        cursor = self.conn.cursor(dictionary=True)
        cursor.execute(sql, params)
        result = cursor.fetchall()
        cursor.close()
        return result

    def execute(self, sql, params=()):
        cursor = self.conn.cursor()
        cursor.execute(sql, params)
        self.conn.commit()
        lid = cursor.lastrowid
        cursor.close()
        return lid

    def close(self):
        if self.conn.is_connected():
            self.conn.close()

def get_db():
    return Database()
