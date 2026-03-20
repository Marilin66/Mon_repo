from .models import Notification


def create_notification(user, type, message, lien=''):
    """
    Crée une notification pour un utilisateur.
    Fonction utilitaire appelée par les autres applications.
    """
    return Notification.objects.create(
        user=user,
        type=type,
        message=message,
        lien=lien,
    )
