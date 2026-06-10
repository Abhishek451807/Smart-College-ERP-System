from django.urls import path
from . import views

urlpatterns = [
    path('', views.DashboardView.as_view(), name='dashboard'),
    path('attendance/', views.AttendanceView.as_view(), name='attendance'),
    path('marks/', views.MarksView.as_view(), name='marks'),
    path('fees/', views.FeesView.as_view(), name='fees'),
    path('timetable/', views.TimetableView.as_view(), name='timetable'),
    path('notices/', views.NoticesView.as_view(), name='notices'),
    path('profile/', views.ProfileView.as_view(), name='profile'),
    path('settings/', views.SettingsView.as_view(), name='settings'),
]
