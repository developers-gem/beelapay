import React from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../features/auth/AuthContext.jsx';

export function ProtectedRoute({ children }) {
  const { user, initializing } = useAuth();

  if (initializing) return null; // could render a splash/skeleton
  if (!user) return <Navigate to="/login" replace />;

  return children;
}

export default ProtectedRoute;
