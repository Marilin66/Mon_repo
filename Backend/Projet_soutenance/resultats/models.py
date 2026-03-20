import uuid

from django.conf import settings
from django.db import models


class Resultat(models.Model):
    """Résultat d'analyse médicale déposé par un laborantin."""

    patient = models.ForeignKey(
        'accounts.Patient', on_delete=models.CASCADE,
        related_name='resultats', verbose_name='patient',
    )
    laborantin = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL,
        null=True, related_name='resultats_deposes',
        verbose_name='déposé par',
    )
    consultation = models.ForeignKey(
        'rendezvous.Consultation', on_delete=models.SET_NULL,
        null=True, blank=True, related_name='resultats',
        verbose_name='consultation associée',
    )
    titre = models.CharField('titre', max_length=255)
    fichier = models.FileField('fichier PDF', upload_to='resultats/%Y/%m/')
    date_analyse = models.DateField("date de l'analyse")
    date_depot = models.DateTimeField('date de dépôt', auto_now_add=True)
    code_acces = models.CharField(
        "code d'accès", max_length=36, unique=True, default=uuid.uuid4, editable=False,
    )
    laboratoire = models.CharField('laboratoire', max_length=200, blank=True, default='')
    partages = models.ManyToManyField(
        'accounts.Medecin', blank=True,
        related_name='resultats_partages',
        verbose_name='partagé avec',
    )

    class Meta:
        verbose_name = 'Résultat'
        verbose_name_plural = 'Résultats'
        ordering = ['-date_depot']

    def __str__(self):
        return f"{self.titre} — {self.patient.user.get_full_name()} ({self.date_analyse})"
