from django.db import models
from core.models import Subject
from students.models import Student
from faculty.models import Faculty

class Attendance(models.Model):
    subject = models.ForeignKey(Subject, on_delete=models.CASCADE)
    faculty = models.ForeignKey(Faculty, on_delete=models.CASCADE)
    date = models.DateField()
    students_present = models.ManyToManyField(Student, related_name='present_attendance', blank=True)
    students_absent = models.ManyToManyField(Student, related_name='absent_attendance', blank=True)

    class Meta:
        unique_together = ('subject', 'date')

    def __str__(self):
        return f"{self.subject.name} - {self.date}"
