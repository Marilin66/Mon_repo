from rest_framework import serializers


class ChatbotQuestionSerializer(serializers.Serializer):
    """Serializer pour la question envoyée au chatbot."""

    question = serializers.CharField(max_length=2000)


class ChatbotReponseSerializer(serializers.Serializer):
    """Serializer pour la réponse du chatbot."""

    question = serializers.CharField()
    reponse = serializers.CharField()
