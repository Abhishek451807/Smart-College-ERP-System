from django.db import models
from django.conf import settings
from core.models import Course

class Student(models.Model):
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='student_profile')
    roll_number = models.CharField(max_length=20, unique=True)
    course = models.ForeignKey(Course, on_delete=models.SET_NULL, null=True)
    semester = models.IntegerField(default=1)
    admission_date = models.DateField()
    parent_name = models.CharField(max_length=100)
    parent_contact = models.CharField(max_length=15)
    dob = models.DateField()
    address = models.TextField()

    def __str__(self):
        if self.user.get_full_name():
            return f"{self.user.get_full_name()} - {self.roll_number}"
        return f"{self.user.username} - {self.roll_number}"
