from pydantic import BaseModel, EmailStr, constr, ValidationError
from typing import Any, Dict
import json

from services.auth import UserService

class RegisterUserInput(BaseModel):
    email: EmailStr
    username: constr(min_length=3, max_length=30, regex=r'^[a-zA-Z0-9_]+$')
    password: constr(min_length=8, max_length=32, regex=r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*#?&]+$')
    full_name: constr(min_length=1)

class RegisterUserOutput(BaseModel):
    success: bool
    message: str

def register_user(input_json: str) -> str:
    try:
        input_data = RegisterUserInput.parse_raw(input_json)
        user_service = UserService()
        created = user_service.create_user(email=input_data.email, username=input_data.username, password=input_data.password, full_name=input_data.full_name)
        
        if not created:
            output = RegisterUserOutput(success=False, message="User already exists or registration failed.")
        else:
            output = RegisterUserOutput(success=True, message="User registered successfully")

    except ValidationError as ve:
        output = RegisterUserOutput(success=False, message=f'Invalid input: {ve}')
    except Exception as e:
        output = RegisterUserOutput(success=False, message=f'Server error: {str(e)}')
    
    return output.json()
    

# for testing

if __name__ == '__main__':
    import sys
    input_json = sys.stdin.read()
    print(register_user(input_json))