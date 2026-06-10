from django.db import models

class Department(models.Model):
    name = models.CharField(max_length=100)
    code = models.CharField(max_length=20, unique=True)
    description = models.TextField(blank=True, null=True)

    def __str__(self):
        return self.name

class Course(models.Model):
    department = models.ForeignKey(Department, on_delete=models.CASCADE, related_name='courses')
    name = models.CharField(max_length=100)
    duration_years = models.IntegerField(default=4)

    def __str__(self):
        return self.name

class Subject(models.Model):
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='subjects')
    name = models.CharField(max_length=100)
    code = models.CharField(max_length=20, unique=True)
    semester = models.IntegerField()

    def __str__(self):
        return f"{self.name} ({self.code})"

class Notice(models.Model):
    TARGET_ROLES = (
        ('ALL', 'All'),
        ('STUDENT', 'Student'),
        ('FACULTY', 'Faculty'),
    )
    title = models.CharField(max_length=200)
    message = models.TextField()
    target_role = models.CharField(max_length=20, choices=TARGET_ROLES, default='ALL')
    date_posted = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.title
