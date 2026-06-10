import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'smart_erp.settings')
django.setup()

from accounts.models import CustomUser

if not CustomUser.objects.filter(username='admin').exists():
    CustomUser.objects.create_superuser('admin', 'admin@smartcollege.edu', 'admin123', role='ADMIN')
    print("Superuser created: admin / admin123")
else:
    print("Superuser already exists")
