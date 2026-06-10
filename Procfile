# Smart College ERP - Procfile for Deployment
# ==============================================

# Web server for Render/Railway
web: gunicorn smart_erp.wsgi:application --bind 0.0.0.0:$PORT

# For local development, use:
# web: python manage.py runserver 0.0.0.0:8000