# main.py

from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr
from typing import Optional, Dict, Any
from motor.motor_asyncio import AsyncIOMotorClient # Asynchronous MongoDB driver
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# --- Configuration ---
app = FastAPI(
    title="Fashion App Profile API",
    description="API for managing user profiles in the Fashion App.",
    version="1.0.0",
)

# CORS configuration: Allows requests from your Flutter app's origin
# In production, replace "*" with your Flutter app's specific domain (e.g., "http://localhost:8080" or "https://your-flutter-app.com")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"], # Allows all origins for development
    allow_credentials=True,
    allow_methods=["*"], # Allows all methods (GET, POST, PUT, DELETE, etc.)
    allow_headers=["*"], # Allows all headers
)

# MongoDB Atlas Connection URI from .env file
MONGODB_URI = os.getenv("mongodb+srv://<nsaribushra36sm>:<tuf469y>@cluster0.fcdwbfv.mongodb.net/?retryWrites=true&w=majority&appName=Cluster0")
DATABASE_NAME = "fashionAppDB" # Your desired database name
COLLECTION_NAME = "users" # Your desired collection name for users

# MongoDB Client instance
client: AsyncIOMotorClient = None
db = None
users_collection = None

# --- Pydantic Models for Request/Response Validation ---

class UserProfileUpdate(BaseModel):
    """Model for updating user profile data."""
    fullName: str
    phoneNumber: str
    address: str

class UserProfileResponse(BaseModel):
    """Model for user profile data returned by the API."""
    id: Optional[str] = None # MongoDB _id will be converted to string
    fullName: str
    email: EmailStr
    phoneNumber: str
    address: str
    role: str = "Explorer" # Default role

    class Config:
        # Allow population by field name (e.g., 'id' instead of '_id')
        populate_by_name = True
        # Custom JSON encoder to handle ObjectId
        json_encoders = {
            # This is typically needed if you return raw MongoDB documents
            # For this example, we'll convert _id to str manually in the endpoint
        }
        # Allow extra fields if they come from MongoDB but aren't in the model
        extra = "allow"


# --- Database Connection Lifecycle Events ---

@app.on_event("startup")
async def startup_db_client():
    """Connects to MongoDB Atlas when the FastAPI application starts up."""
    global client, db, users_collection
    try:
        client = AsyncIOMotorClient(MONGODB_URI)
        await client.admin.command('ping') # Test connection
        db = client[DATABASE_NAME]
        users_collection = db[COLLECTION_NAME]
        print("Successfully connected to MongoDB Atlas!")
    except Exception as e:
        print(f"Failed to connect to MongoDB Atlas: {e}")
        # In a real application, you might want to log this error and exit
        # For development, we'll let the app start but requests will fail
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                            detail="Could not connect to database.")

@app.on_event("shutdown")
async def shutdown_db_client():
    """Closes the MongoDB connection when the FastAPI application shuts down."""
    if client:
        client.close()
        print("MongoDB client disconnected.")

# --- API Endpoints ---

@app.get("/api/profile/{email}", response_model=UserProfileResponse)
async def get_user_profile(email: EmailStr):
    """
    Fetches a user's profile by email.
    If the user is not found, a default profile is returned.
    """
    if not users_collection:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                            detail="Database not initialized.")

    user_data = await users_collection.find_one({"email": email})

    if user_data:
        # Convert ObjectId to string for the response model
        user_data["id"] = str(user_data["_id"])
        # Remove sensitive data like password if it were stored here
        user_data.pop("password", None)
        return UserProfileResponse(**user_data)
    else:
        # If user not found, return a default/empty profile
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found, returning default profile.",
            headers={
                "X-Default-Profile": "true" # Custom header to indicate default profile
            }
        )
        # Alternatively, for a 200 OK with default data:
        # return UserProfileResponse(
        #     fullName="Guest User",
        #     email=email,
        #     phoneNumber="N/A",
        #     address="N/A",
        #     role="Explorer"
        # )


@app.put("/api/profile/{email}", response_model=Dict[str, str])
async def update_user_profile(email: EmailStr, profile_update: UserProfileUpdate):
    """
    Updates a user's profile by email.
    If the user does not exist, a new profile is created (upsert).
    """
    if not users_collection:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                            detail="Database not initialized.")

    # Data to update
    update_data = profile_update.dict()

    try:
        result = await users_collection.update_one(
            {"email": email}, # Filter: find user by email
            {"$set": update_data}, # Update fields
            upsert=True # If user doesn't exist, create them
        )

        if result.matched_count > 0 or result.upserted_id:
            return {"message": "Profile updated successfully!"}
        else:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND,
                                detail="User not found for update.")
    except Exception as e:
        print(f"Error updating user profile: {e}")
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                            detail="Internal server error while updating profile.")

# To run this file:
# 1. Save it as main.py
# 2. Run 'uvicorn main:app --reload' in your terminal
# This will start the server on http://127.0.0.1:8000
