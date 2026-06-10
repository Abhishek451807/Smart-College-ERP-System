from django.db import models
from students.models import Student
from core.models import Subject

class Marks(models.Model):
    GRADE_CHOICES = (
        ('O', 'Outstanding'),
        ('A+', 'Excellent'),
        ('A', 'Very Good'),
        ('B+', 'Good'),
        ('B', 'Above Average'),
        ('C', 'Average'),
        ('P', 'Pass'),
        ('F', 'Fail'),
    )
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='marks')
    subject = models.ForeignKey(Subject, on_delete=models.CASCADE)
    internal_marks = models.DecimalField(max_digits=5, decimal_places=2, default=0.0)
    external_marks = models.DecimalField(max_digits=5, decimal_places=2, default=0.0)
    total = models.DecimalField(max_digits=5, decimal_places=2, editable=False)
    grade = models.CharField(max_length=2, choices=GRADE_CHOICES, blank=True)

    class Meta:
        unique_together = ('student', 'subject')

    def save(self, *args, **kwargs):
        self.total = self.internal_marks + self.external_marks
        
        # simple grading logic
        pct = (self.total / 100) * 100 # assuming out of 100
        if pct >= 90: self.grade = 'O'
        elif pct >= 80: self.grade = 'A+'
        elif pct >= 70: self.grade = 'A'
        elif pct >= 60: self.grade = 'B+'
        elif pct >= 50: self.grade = 'B'
        elif pct >= 45: self.grade = 'C'
        elif pct >= 40: self.grade = 'P'
        else: self.grade = 'F'
            
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.student.roll_number} - {self.subject.name}"
