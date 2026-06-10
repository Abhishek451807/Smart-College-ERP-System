import os
import django
from decimal import Decimal
from datetime import date, timedelta

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'smart_erp.settings')
django.setup()

from django.contrib.auth import get_user_model
from core.models import Department, Course, Subject, Notice
from students.models import Student
from faculty.models import Faculty
from exams.models import Marks
from fees.models import FeeCollection
from attendance.models import Attendance

User = get_user_model()

def populate():
    # 1. We assume the current user logged in is someone. Let's find "Akarsh" if exists, else create.
    try:
        user = User.objects.get(first_name__icontains='Akarsh')
    except User.DoesNotExist:
        try:
            user = User.objects.get(username='akarsh')
        except User.DoesNotExist:
            user, created = User.objects.get_or_create(username='akarsh', defaults={
                'first_name': 'Akarsh',
                'email': 'ad4759869@gmail.com',
                'role': 'STUDENT'
            })
            if created:
                user.set_password('password123')
                user.save()
    except User.MultipleObjectsReturned:
        user = User.objects.filter(first_name__icontains='Akarsh').first()

    # Make sure role is set to STUDENT
    user.role = 'STUDENT'
    user.save()

    # 2. Departments & Courses
    dept, _ = Department.objects.get_or_create(name='Computer Science', code='CSE')
    course, _ = Course.objects.get_or_create(name='B.Tech CSE', department=dept, duration_years=4)

    # 3. Subjects for 3rd semester
    subj1, _ = Subject.objects.get_or_create(name='Data Structures', code='CS201', course=course, semester=3)
    subj2, _ = Subject.objects.get_or_create(name='Database Systems', code='CS202', course=course, semester=3)
    subj3, _ = Subject.objects.get_or_create(name='Operating Systems', code='CS203', course=course, semester=3)
    subj4, _ = Subject.objects.get_or_create(name='Computer Networks', code='CS204', course=course, semester=3)

    # 4. Student profile for Akarsh
    student, created = Student.objects.get_or_create(user=user, defaults={
        'roll_number': '12345678',
        'course': course,
        'semester': 3,
        'admission_date': date(2025, 8, 1),
        'parent_name': 'Parent Name',
        'parent_contact': '9876543210',
        'dob': date(2005, 1, 1),
        'address': '123 Tech Street, Silicon Valley'
    })
    # Ensure course and semester are set
    student.course = course
    student.semester = 3
    student.save()

    # 5. Faculty
    faculty_user, _ = User.objects.get_or_create(username='dr_smith', defaults={
        'first_name': 'Dr. Smith',
        'role': 'FACULTY'
    })
    if _:
        faculty_user.set_password('password123')
        faculty_user.save()

    faculty, _ = Faculty.objects.get_or_create(user=faculty_user, defaults={
        'employee_id': 'EMP001',
        'department': dept,
        'designation': 'Professor',
        'joining_date': date(2020, 1, 1),
        'qualifications': 'Ph.D. in Computer Science',
    })
    faculty.assigned_subjects.set([subj1, subj2, subj3, subj4])

    # 6. Marks for Akarsh
    Marks.objects.update_or_create(student=student, subject=subj1, defaults={'internal_marks': Decimal('35.5'), 'external_marks': Decimal('55.0')})
    Marks.objects.update_or_create(student=student, subject=subj2, defaults={'internal_marks': Decimal('32.0'), 'external_marks': Decimal('48.0')})
    Marks.objects.update_or_create(student=student, subject=subj3, defaults={'internal_marks': Decimal('38.0'), 'external_marks': Decimal('58.0')})
    Marks.objects.update_or_create(student=student, subject=subj4, defaults={'internal_marks': Decimal('30.0'), 'external_marks': Decimal('45.0')})

    # 7. Notices
    Notice.objects.get_or_create(title='Mid-Term Examination Schedule Released', defaults={'message': 'The mid-term exams will start from the 15th of next month. Please check the timetable section for detailed scheduling.', 'target_role': 'ALL'})
    Notice.objects.get_or_create(title='Fee Submission Deadline Approach', defaults={'message': 'A gentle reminder that the last date for submitting your semester fees is approaching. Pay before the due date to avoid late fines.', 'target_role': 'STUDENT'})
    Notice.objects.get_or_create(title='Upcoming Tech Symposium', defaults={'message': 'The annual Tech Symposium is scheduled for next Friday. All students are encouraged to participate and present their projects.', 'target_role': 'ALL'})

    # 8. Fees
    FeeCollection.objects.update_or_create(
        student=student, 
        receipt_number='REC001', 
        defaults={
            'total_amount': Decimal('50000.00'),
            'paid_amount': Decimal('50000.00'),
            'due_date': date(2025, 9, 10),
            'payment_date': date(2025, 9, 5)
        }
    )
    FeeCollection.objects.update_or_create(
        student=student, 
        receipt_number='REC002', 
        defaults={
            'total_amount': Decimal('50000.00'),
            'paid_amount': Decimal('20000.00'),
            'due_date': date(2026, 2, 10),
        }
    )

    # 9. Attendance
    att1, _ = Attendance.objects.get_or_create(subject=subj1, faculty=faculty, date=date.today() - timedelta(days=1))
    att1.students_present.add(student)
    att2, _ = Attendance.objects.get_or_create(subject=subj2, faculty=faculty, date=date.today() - timedelta(days=1))
    att2.students_present.add(student)
    att3, _ = Attendance.objects.get_or_create(subject=subj3, faculty=faculty, date=date.today() - timedelta(days=2))
    att3.students_absent.add(student)
    att4, _ = Attendance.objects.get_or_create(subject=subj4, faculty=faculty, date=date.today() - timedelta(days=2))
    att4.students_present.add(student)

    print(f"Database populated perfectly! Mock data generated for student: {student.user.first_name} {student.user.last_name}")

if __name__ == '__main__':
    populate()
