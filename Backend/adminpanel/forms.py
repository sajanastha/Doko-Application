from django import forms
from django.contrib.auth.forms import AuthenticationForm

from reports.models import ProfileReport


class AdminAuthenticationForm(AuthenticationForm):
    username = forms.CharField(
        widget=forms.TextInput(
            attrs={
                'autofocus': True,
                'autocomplete': 'username',
                'class': 'form-input',
                'placeholder': 'Username',
            }
        )
    )
    password = forms.CharField(
        strip=False,
        widget=forms.PasswordInput(
            attrs={
                'autocomplete': 'current-password',
                'class': 'form-input',
                'placeholder': 'Password',
            }
        ),
    )


class ReportReviewForm(forms.ModelForm):
    class Meta:
        model = ProfileReport
        fields = ['status', 'admin_notes']
        widgets = {
            'status': forms.Select(attrs={'class': 'form-input'}),
            'admin_notes': forms.Textarea(
                attrs={
                    'class': 'form-input',
                    'rows': 5,
                    'placeholder': 'Add review notes...',
                }
            ),
        }
