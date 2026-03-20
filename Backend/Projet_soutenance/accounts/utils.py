import uuid

from django.conf import settings
from django.core.mail import send_mail
from django.template.loader import render_to_string
from django.utils.html import strip_tags


def generate_email_verification_token():
    """Génère un token unique pour la vérification d'email."""
    return str(uuid.uuid4())


def send_verification_email(user, token):
    """Envoie un email de vérification au patient inscrit."""
    verification_url = f"{settings.FRONTEND_URL}/verify-email/{token}"

    html_message = render_to_string('accounts/emails/verification_email.html', {
        'user': user,
        'verification_url': verification_url,
    })
    plain_message = strip_tags(html_message)

    send_mail(
        subject="Confirmez votre adresse email - E-Santé Bénin",
        message=plain_message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[user.email],
        html_message=html_message,
        fail_silently=False,
    )


def send_account_created_email(user, password):
    """Envoie un email avec les identifiants de connexion lors de la création d'un compte."""
    html_message = render_to_string('accounts/emails/account_created.html', {
        'user': user,
        'password': password,
        'login_url': f"{settings.FRONTEND_URL}/login",
    })
    plain_message = strip_tags(html_message)

    send_mail(
        subject="Votre compte a été créé - E-Santé Bénin",
        message=plain_message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[user.email],
        html_message=html_message,
        fail_silently=False,
    )


def send_password_reset_email(user, token):
    """Envoie un email de réinitialisation de mot de passe."""
    reset_url = f"{settings.FRONTEND_URL}/reset-password/{token}"

    html_message = render_to_string('accounts/emails/password_reset.html', {
        'user': user,
        'reset_url': reset_url,
    })
    plain_message = strip_tags(html_message)

    send_mail(
        subject="Réinitialisation de mot de passe - E-Santé Bénin",
        message=plain_message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[user.email],
        html_message=html_message,
        fail_silently=False,
    )
