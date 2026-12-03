"""Run from repository root: python check_environment.py"""
from pathlib import Path
import importlib

required = ["pandas","numpy","sklearn","sqlalchemy","pymysql","dotenv","matplotlib"]
print("Checking Python packages...")
failed=[]
for package in required:
    try:
        importlib.import_module(package)
        print("  OK  ", package)
    except Exception as exc:
        failed.append(package)
        print("  FAIL", package, exc)

if not Path('.env').exists():
    print("\nNo .env file found. Copy .env.example to .env after MySQL setup.")
else:
    try:
        import os
        from dotenv import load_dotenv
        from sqlalchemy import create_engine, text
        load_dotenv('.env')
        engine=create_engine(
            f"mysql+pymysql://{os.getenv('MYSQL_USER')}:{os.getenv('MYSQL_PASSWORD')}"
            f"@{os.getenv('MYSQL_HOST','localhost')}:{os.getenv('MYSQL_PORT','3306')}"
            f"/{os.getenv('MYSQL_DATABASE','digital_offer_analytics')}"
        )
        with engine.connect() as conn:
            value=conn.execute(text('SELECT 1')).scalar()
        print("\nMySQL connection: OK", value)
    except Exception as exc:
        print("\nMySQL connection: FAILED")
        print(exc)

if failed:
    print("\nInstall missing packages with: pip install -r requirements.txt")
