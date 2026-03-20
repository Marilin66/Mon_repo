from django.urls import path

from . import views

app_name = 'chatbot'

urlpatterns = [
    path('ask/', views.ChatbotAskView.as_view(), name='chatbot-ask'),
]
