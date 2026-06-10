# Smart College ERP - Deployment Guide

This guide covers deploying your Smart College ERP to production platforms like Render or Railway.

## Prerequisites

1. **Git** installed
2. **Python 3.10+** installed
3. **PostgreSQL** database (recommended for production)

---

## Step 1: Prepare Your Code

### 1.1 Update requirements.txt
```bash
pip freeze > requirements.txt
```

### 1.2 Create production settings
```bash
cp smart_erp/settings.py smart_erp/settings_production.py
# Edit settings_production.py with production values
```

### 1.3 Create .env file
```bash
cp .env.example .env
# Edit .env with your values
```

### 1.4 Update settings.py to use .env
```python
# Add at the top of smart_erp/settings.py
from dotenv import load_dotenv
load_dotenv()
```

---

## Step 2: Database Setup

### Option A: PostgreSQL (Recommended)

1. Create a PostgreSQL database
2. Update DATABASES in settings:

```python
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.postgresql',
        'NAME': 'your_db_name',
        'USER': 'your_db_user',
        'PASSWORD': 'your_db_password',
        'HOST': 'your_db_host',
        'PORT': '5432',
    }
}
```

### Option B: Use Render's PostgreSQL

1. Create a new Web Service on Render
2. Add a PostgreSQL database
3. Use the provided environment variables

---

## Step 3: Deploy to Render

### 3.1 Push to GitHub
```bash
git add .
git commit -m "Production ready"
git push origin main
```

### 3.2 Create Render Account
1. Go to [render.com](https://render.com)
2. Sign up with GitHub

### 3.3 Create New Web Service
1. Click "New +" → "Web Service"
2. Connect your GitHub repository
3. Configure:
   - **Build Command**: `pip install -r requirements.txt`
   - **Start Command**: `gunicorn smart_erp.wsgi:application --bind 0.0.0.0:$PORT`
4. Add Environment Variables:
   - `DJANGO_SECRET_KEY`: Generate a secure key
   - `PYTHON_VERSION`: `3.10.0` (or your version)
5. Click "Create Web Service"

### 3.4 Run Migrations
After deployment, click on "Shell" in Render dashboard:
```bash
python manage.py migrate
python manage.py createsuperuser
```

---

## Step 4: Deploy to Railway

### 4.1 Create Railway Account
1. Go to [railway.app](https://railway.app)
2. Sign up with GitHub

### 4.2 Create New Project
1. Click "New Project"
2. Select "Deploy from GitHub repo"
3. Choose your repository

### 4.3 Add PostgreSQL
1. Click "New" → "Database" → "PostgreSQL"
2. Copy the connection string

### 4.4 Configure Environment
1. Go to "Variables" tab
2. Add:
   - `DATABASE_URL`: Your PostgreSQL connection string
   - `DJANGO_SECRET_KEY`: Generate a secure key
   - `DEBUG`: `False`

### 4.5 Deploy
1. Railway will automatically deploy
2. Click on "Deploy" button if needed

---

## Step 5: Static Files & Media

### For Render/Railway:

1. Add WhiteNoise to middleware:
```python
MIDDLEWARE = [
    # ...
    'whitenoise.middleware.WhiteNoiseMiddleware',
    # ...
]
```

2. Update static files:
```bash
python manage.py collectstatic
```

---

## Step 6: Verify Deployment

### Checklist:
- [ ] Application loads without errors
- [ ] Login/Logout works
- [ ] Database connections work
- [ ] Static files are served
- [ ] Admin panel is accessible

### Common Issues:

1. **500 Error**
   - Check DEBUG=True temporarily to see error
   - Verify environment variables

2. **Static files not loading**
   - Run `python manage.py collectstatic`
   - Check WhiteNoise is configured

3. **Database connection failed**
   - Verify DATABASE_URL
   - Check PostgreSQL is running

---

## Quick Commands Reference

```bash
# Local development
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver

# Production build
python manage.py collectstatic
gunicorn smart_erp.wsgi:application

# Create superuser
python manage.py createsuperuser
```

---

## Support

For issues, check:
1. Django logs: `python manage.py check`
2. Database: `python manage.py showmigrations`
3. Static files: `python manage.py findstatic .`

---

**Note**: Always keep DEBUG=False in production!