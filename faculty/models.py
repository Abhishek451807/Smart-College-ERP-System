from django.db import models
from django.conf import settings
from core.models import Department, Subject

class Faculty(models.Model):
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='faculty_profile')
    employee_id = models.CharField(max_length=20, unique=True)
    department = models.ForeignKey(Department, on_delete=models.SET_NULL, null=True)
    designation = models.CharField(max_length=50)
    joining_date = models.DateField()
    qualifications = models.TextField()
    assigned_subjects = models.ManyToManyField(Subject, blank=True)

    def __str__(self):
        if self.user.get_full_name():
            return f"{self.user.get_full_name()} - {self.employee_id}"
        return f"{self.user.username} - {self.employee_id}"
