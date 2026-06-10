from django.db import models
from students.models import Student

class FeeCollection(models.Model):
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='fees')
    total_amount = models.DecimalField(max_digits=10, decimal_places=2)
    paid_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0.00)
    due_date = models.DateField()
    receipt_number = models.CharField(max_length=50, unique=True, blank=True, null=True)
    payment_date = models.DateField(blank=True, null=True)

    @property
    def pending_amount(self):
        return self.total_amount - self.paid_amount

    def __str__(self):
        return f"{self.student.roll_number} - {self.total_amount}"
