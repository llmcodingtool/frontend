#!/bin/bash

echo "? Starting Frontend Setup..."

# 1. Create Vite Project (using template)
# We use npm create vite directly with flags to speed it up
npm create vite@latest forum-frontend -- --template react-ts

cd forum-frontend

# 2. Install Dependencies
echo "? Installing dependencies..."
npm install
npm install axios react-router-dom lucide-react clsx tailwind-merge
npm install -D tailwindcss postcss autoprefixer

# 3. Initialize Tailwind
npx tailwindcss init -p

# 4. Configure Tailwind
cat << 'EOF' > tailwind.config.js
/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {},
  },
  plugins: [],
}
EOF

# 5. Add Base CSS
cat << 'EOF' > src/index.css
@tailwind base;
@tailwind components;
@tailwind utilities;

body {
  background-color: #f3f4f6;
}
EOF

# 6. Create Project Structure
mkdir -p src/components
mkdir -p src/pages
mkdir -p src/context
mkdir -p src/utils

# --- WRITING SOURCE FILES ---

# 7. Utils - API
cat << 'EOF' > src/utils/api.ts
import axios from 'axios';

// CHANGE THIS IP TO YOUR BACKEND SERVER IP
const API_URL = 'http://192.168.1.1:3000';

const api = axios.create({
  baseURL: API_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

api.interceptors.request.use((config) => {
  const token = localStorage.getItem('token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

export default api;
EOF

# 8. Context - Auth
cat << 'EOF' > src/context/AuthContext.tsx
import React, { createContext, useState, useEffect, useContext } from 'react';
import api from '../utils/api';

interface AuthContextType {
  user: any;
  login: (token: string, userData?: any) => void;
  logout: () => void;
  isAuthenticated: boolean;
}

const AuthContext = createContext<AuthContextType>(null!);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [user, setUser] = useState<any>(null);
  const [isAuthenticated, setIsAuthenticated] = useState(false);

  useEffect(() => {
    const token = localStorage.getItem('token');
    if (token) {
      // In a real app, you would validate the token with the backend here
      setIsAuthenticated(true);
      // We assume the token is valid for this demo
    }
  }, []);

  const login = (token: string, userData?: any) => {
    localStorage.setItem('token', token);
    setIsAuthenticated(true);
    if(userData) setUser(userData);
  };

  const logout = () => {
    localStorage.removeItem('token');
    setIsAuthenticated(false);
    setUser(null);
  };

  return (
    <AuthContext.Provider value={{ user, login, logout, isAuthenticated }}>
      {children}
    </AuthContext.Provider>
  );
};

export const useAuth = () => useContext(AuthContext);
EOF

# 9. Components - Navbar
cat << 'EOF' > src/components/Navbar.tsx
import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import { MessageSquare, LogOut, User, Home } from 'lucide-react';

export const Navbar = () => {
  const { logout } = useAuth();
  const navigate = useNavigate();

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  return (
    <nav className="bg-white shadow-md p-4 mb-6">
      <div className="container mx-auto flex justify-between items-center">
        <Link to="/" className="text-xl font-bold text-blue-600 flex items-center gap-2">
          <Home size={20} /> ForumApp
        </Link>
        <div className="flex gap-6">
          <Link to="/messages" className="text-gray-600 hover:text-blue-500 flex items-center gap-1">
            <MessageSquare size={18} /> Messages
          </Link>
          <button onClick={handleLogout} className="text-gray-600 hover:text-red-500 flex items-center gap-1">
            <LogOut size={18} /> Logout
          </button>
        </div>
      </div>
    </nav>
  );
};
EOF

# 10. Components - DynamicForm (The Questionnaire)
cat << 'EOF' > src/components/DynamicPostForm.tsx
import React, { useState } from 'react';

interface SchemaField {
  key: string;
  type: string;
  required: boolean;
}

interface Props {
  schema: SchemaField[];
  onSubmit: (data: any) => void;
}

export const DynamicPostForm: React.FC<Props> = ({ schema, onSubmit }) => {
  const [formData, setFormData] = useState<any>({});

  const handleChange = (key: string, value: any) => {
    setFormData((prev: any) => ({ ...prev, [key]: value }));
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    onSubmit(formData);
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4 bg-gray-50 p-4 rounded border">
      <h3 className="font-semibold text-gray-700">New Post (Questionnaire)</h3>
      {schema.map((field) => (
        <div key={field.key}>
          <label className="block text-sm font-medium text-gray-700 capitalize mb-1">
            {field.key} {field.required && '*'}
          </label>

          {field.type === 'text' && (
            <input
              type="text"
              required={field.required}
              className="w-full p-2 border rounded"
              onChange={(e) => handleChange(field.key, e.target.value)}
            />
          )}

          {field.type === 'number' && (
            <input
              type="number"
              required={field.required}
              className="w-full p-2 border rounded"
              onChange={(e) => handleChange(field.key, Number(e.target.value))}
            />
          )}

          {field.type === 'boolean' && (
             <select
               className="w-full p-2 border rounded"
               onChange={(e) => handleChange(field.key, e.target.value === 'true')}
             >
               <option value="">Select...</option>
               <option value="true">Yes</option>
               <option value="false">No</option>
             </select>
          )}
        </div>
      ))}
      <button type="submit" className="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700">
        Submit Post
      </button>
    </form>
  );
};
EOF

# 11. Pages - Login/Register
cat << 'EOF' > src/pages/AuthPage.tsx
import React, { useState } from 'react';
import { useAuth } from '../context/AuthContext';
import { useNavigate } from 'react-router-dom';
import api from '../utils/api';

export const AuthPage = () => {
  const [isLogin, setIsLogin] = useState(true);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [username, setUsername] = useState('');
  const { login } = useAuth();
  const navigate = useNavigate();

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      if (isLogin) {
        const res = await api.post('/auth/signin', { email, password });
        login(res.data.token);
        navigate('/');
      } else {
        await api.post('/auth/signup', { username, email, password });
        alert('Account created! Please login.');
        setIsLogin(true);
      }
    } catch (err: any) {
      alert(err.response?.data?.error || 'An error occurred');
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-100">
      <div className="bg-white p-8 rounded shadow-lg w-96">
        <h2 className="text-2xl font-bold mb-6 text-center">{isLogin ? 'Sign In' : 'Sign Up'}</h2>
        <form onSubmit={handleSubmit} className="space-y-4">
          {!isLogin && (
            <input
              placeholder="Username"
              className="w-full p-2 border rounded"
              value={username}
              onChange={e => setUsername(e.target.value)}
            />
          )}
          <input
            placeholder="Email"
            type="email"
            className="w-full p-2 border rounded"
            value={email}
            onChange={e => setEmail(e.target.value)}
          />
          <input
            placeholder="Password"
            type="password"
            className="w-full p-2 border rounded"
            value={password}
            onChange={e => setPassword(e.target.value)}
          />
          <button className="w-full bg-blue-600 text-white py-2 rounded hover:bg-blue-700">
            {isLogin ? 'Login' : 'Register'}
          </button>
        </form>
        <button
          onClick={() => setIsLogin(!isLogin)}
          className="w-full text-center mt-4 text-sm text-blue-500 hover:underline"
        >
          {isLogin ? 'Need an account? Sign up' : 'Have an account? Login'}
        </button>
      </div>
    </div>
  );
};
EOF

# 12. Pages - Dashboard (Groups)
cat << 'EOF' > src/pages/Dashboard.tsx
import React, { useEffect, useState } from 'react';
import api from '../utils/api';
import { Link } from 'react-router-dom';
import { Navbar } from '../components/Navbar';
import { Plus, Users } from 'lucide-react';

export const Dashboard = () => {
  const [groups, setGroups] = useState<any[]>([]); // In real app, fetch My Groups
  const [inviteCode, setInviteCode] = useState('');

  // Mocking "My Groups" logic by creating a new group for demo visualization
  // or implementing a "Get My Groups" API in backend (which we missed in backend code provided previously)
  // For now, let's allow creating a group and showing the result.

  const createGroup = async () => {
    const name = prompt("Group Name:");
    const code = prompt("Invite Code:");
    if (!name || !code) return;
    try {
      const res = await api.post('/groups', { name, inviteCode: code, requireApproval: false });
      setGroups([...groups, res.data]);
    } catch (err) { alert('Failed to create'); }
  };

  const joinGroup = async () => {
    try {
      await api.post('/groups/join', { inviteCode });
      alert('Joined!');
      setInviteCode('');
    } catch (err: any) { alert(err.response?.data?.error); }
  };

  return (
    <div className="min-h-screen bg-gray-100">
      <Navbar />
      <div className="container mx-auto p-4">
        <div className="flex justify-between items-center mb-6">
          <h1 className="text-2xl font-bold">My Groups</h1>
          <button onClick={createGroup} className="bg-green-600 text-white px-4 py-2 rounded flex items-center gap-2">
            <Plus size={18} /> Create Group
          </button>
        </div>

        <div className="bg-white p-4 rounded shadow mb-6">
          <h3 className="font-semibold mb-2">Join a Group</h3>
          <div className="flex gap-2">
            <input
              value={inviteCode}
              onChange={e => setInviteCode(e.target.value)}
              placeholder="Enter Invite Code"
              className="border p-2 rounded flex-1"
            />
            <button onClick={joinGroup} className="bg-blue-600 text-white px-4 py-2 rounded">Join</button>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          {groups.map(g => (
            <Link key={g.id} to={`/groups/${g.id}`} className="bg-white p-6 rounded shadow hover:shadow-lg transition">
              <div className="flex items-center gap-3 mb-2 text-blue-600">
                <Users />
                <h3 className="font-bold text-lg">{g.name}</h3>
              </div>
              <p className="text-gray-500 text-sm">Code: {g.inviteCode}</p>
            </Link>
          ))}
          {groups.length === 0 && <p className="text-gray-500">Create a group to see it here.</p>}
        </div>
      </div>
    </div>
  );
};
EOF

# 13. Pages - Group Detail & Topics
cat << 'EOF' > src/pages/GroupDetail.tsx
import React, { useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { Navbar } from '../components/Navbar';
import api from '../utils/api';
import { PlusCircle } from 'lucide-react';

export const GroupDetail = () => {
  const { groupId } = useParams();
  const [topics, setTopics] = useState<any[]>([]);
  const [loading, setLoading] = useState(false); // In real app use useEffect to fetch topics

  // Note: Backend endpoint to GET topics was not explicitly created in the previous prompt's "list".
  // Assuming we might have missed `GET /groups/:id/topics` or similar.
  // IMPORTANT: Since we can't modify backend here, I will implement the Create Topic UI
  // and store them in local state for this session visualization,
  // OR we assume the user adds the GET endpoint.
  // For this demo, let's allow creating a topic and clicking it.

  const createTopic = async () => {
    const title = prompt("Topic Title:");
    if (!title) return;

    // Hardcoded schema for demo purposes
    const postSchema = [
      { key: "message", type: "text", required: true },
      { key: "mood", type: "number", required: false }
    ];

    try {
      const res = await api.post(`/groups/${groupId}/topics`, { title, postSchema });
      setTopics([...topics, res.data]);
    } catch (err: any) { alert(err.response?.data?.error || "Error. Are you admin?"); }
  };

  return (
    <div className="min-h-screen bg-gray-100">
      <Navbar />
      <div className="container mx-auto p-4">
        <div className="flex justify-between items-center mb-6">
          <h1 className="text-2xl font-bold">Group Topics</h1>
          <button onClick={createTopic} className="bg-indigo-600 text-white px-4 py-2 rounded flex items-center gap-2">
            <PlusCircle size={18} /> New Topic
          </button>
        </div>

        <div className="space-y-4">
          {topics.map(topic => (
            <Link key={topic.id} to={`/topics/${topic.id}`} state={{ topic }} className="block bg-white p-4 rounded shadow hover:bg-gray-50">
              <h3 className="font-bold text-lg">{topic.title}</h3>
              <p className="text-xs text-gray-400 mt-1">Schema: {JSON.stringify(topic.postSchema)}</p>
            </Link>
          ))}
           {topics.length === 0 && <p className="text-gray-500">No topics yet. Create one (Admin only).</p>}
        </div>
      </div>
    </div>
  );
};
EOF

# 14. Pages - Topic View (Posts)
cat << 'EOF' > src/pages/TopicView.tsx
import React, { useState } from 'react';
import { useLocation, useParams, Link } from 'react-router-dom';
import { Navbar } from '../components/Navbar';
import { DynamicPostForm } from '../components/DynamicPostForm';
import api from '../utils/api';

export const TopicView = () => {
  const { topicId } = useParams();
  const location = useLocation();
  const topic = location.state?.topic; // Passing data via router state for simplicity
  const [posts, setPosts] = useState<any[]>([]);

  const handlePostSubmit = async (data: any) => {
    try {
      const res = await api.post(`/posts/${topicId}`, {
        content: data,
        visibility: 'GROUP'
      });
      setPosts([res.data, ...posts]);
    } catch (err: any) {
      alert(err.response?.data?.error);
    }
  };

  const handleComment = async (postId: string) => {
    const content = prompt("Comment:");
    if(!content) return;
    try {
      await api.post(`/posts/${postId}/comments`, { content });
      alert("Comment added! (Reload to see - simplified for demo)");
    } catch (err) { alert("Failed"); }
  };

  if (!topic) return <div>Topic not found (Please navigate from Group page)</div>;

  return (
    <div className="min-h-screen bg-gray-100">
      <Navbar />
      <div className="container mx-auto p-4 flex gap-6">
        {/* Left: Feed */}
        <div className="flex-1 space-y-6">
           <div className="bg-white p-4 rounded shadow">
             <h1 className="text-2xl font-bold mb-2">{topic.title}</h1>
             <p className="text-gray-500 text-sm">Topic ID: {topicId}</p>
           </div>

           {posts.map(post => (
             <div key={post.id} className="bg-white p-4 rounded shadow border-l-4 border-blue-500">
               <div className="flex justify-between text-sm text-gray-500 mb-2">
                 <span>Author: {post.authorId}</span>
                 <span>{new Date(post.createdAt).toLocaleTimeString()}</span>
               </div>

               {/* Render JSON Content */}
               <div className="bg-gray-50 p-3 rounded mb-3 font-mono text-sm">
                 {Object.entries(post.content).map(([key, val]: any) => (
                   <div key={key}><span className="font-bold">{key}:</span> {val.toString()}</div>
                 ))}
               </div>

               <div className="flex gap-4 border-t pt-2">
                  <button onClick={() => handleComment(post.id)} className="text-blue-600 text-sm hover:underline">Comment</button>
                  <Link to={`/users/${post.authorId}`} className="text-gray-600 text-sm hover:underline">View Profile</Link>
               </div>
             </div>
           ))}
        </div>

        {/* Right: Form */}
        <div className="w-80">
          <DynamicPostForm schema={topic.postSchema || []} onSubmit={handlePostSubmit} />
        </div>
      </div>
    </div>
  );
};
EOF

# 15. Pages - Messages
cat << 'EOF' > src/pages/Messages.tsx
import React, { useEffect, useState } from 'react';
import { Navbar } from '../components/Navbar';
import api from '../utils/api';

export const Messages = () => {
  const [messages, setMessages] = useState<any[]>([]);
  const [toUser, setToUser] = useState('');
  const [content, setContent] = useState('');

  useEffect(() => {
    fetchMessages();
  }, []);

  const fetchMessages = async () => {
    try {
      const res = await api.get('/messages');
      setMessages(res.data);
    } catch (err) { console.error(err); }
  };

  const sendMessage = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      await api.post('/messages', { receiverId: toUser, content });
      setContent('');
      fetchMessages();
      alert('Sent!');
    } catch (err: any) { alert(err.response?.data?.error); }
  };

  return (
    <div className="min-h-screen bg-gray-100">
      <Navbar />
      <div className="container mx-auto p-4 flex gap-6">

        {/* Inbox */}
        <div className="flex-1 bg-white rounded shadow p-4">
          <h2 className="text-xl font-bold mb-4">Inbox</h2>
          <div className="space-y-3">
            {messages.map(msg => (
              <div key={msg.id} className={`p-3 rounded border ${!msg.receiverId ? 'bg-yellow-50 border-yellow-200' : 'bg-gray-50'}`}>
                <div className="flex justify-between font-semibold text-sm mb-1">
                   <span>{msg.sender?.username || 'System'}</span>
                   <span className="text-gray-400">{new Date(msg.createdAt).toLocaleDateString()}</span>
                </div>
                <p>{msg.content}</p>
                {!msg.receiverId && <span className="text-xs text-yellow-600 font-bold">BROADCAST</span>}
              </div>
            ))}
          </div>
        </div>

        {/* Send Form */}
        <div className="w-80 bg-white rounded shadow p-4 h-fit">
          <h2 className="text-xl font-bold mb-4">Send Message</h2>
          <form onSubmit={sendMessage} className="space-y-3">
            <input
              placeholder="Receiver ID (UUID)"
              value={toUser}
              onChange={e => setToUser(e.target.value)}
              className="w-full border p-2 rounded"
            />
            <textarea
              placeholder="Message..."
              value={content}
              onChange={e => setContent(e.target.value)}
              className="w-full border p-2 rounded h-24"
            />
            <button className="w-full bg-blue-600 text-white py-2 rounded">Send</button>
          </form>
        </div>

      </div>
    </div>
  );
};
EOF

# 16. Pages - User Profile
cat << 'EOF' > src/pages/Profile.tsx
import React, { useEffect, useState } from 'react';
import { useParams } from 'react-router-dom';
import { Navbar } from '../components/Navbar';
import api from '../utils/api';

export const Profile = () => {
  const { userId } = useParams();
  const [profile, setProfile] = useState<any>(null);

  useEffect(() => {
    loadProfile();
  }, [userId]);

  const loadProfile = async () => {
    try {
      const res = await api.get(`/users/${userId}`);
      setProfile(res.data);
    } catch (err) { alert("User not found"); }
  };

  const followUser = async () => {
    try {
      await api.post(`/users/${userId}/follow`);
      alert("Followed! Reload to see if they follow you back.");
      loadProfile();
    } catch (err: any) { alert(err.response?.data?.error); }
  };

  if (!profile) return <div>Loading...</div>;

  return (
    <div className="min-h-screen bg-gray-100">
      <Navbar />
      <div className="container mx-auto p-4 flex justify-center">
        <div className="bg-white p-8 rounded shadow w-96 text-center">
          <div className="w-24 h-24 bg-blue-200 rounded-full mx-auto mb-4 flex items-center justify-center text-3xl font-bold text-blue-600">
            {profile.username?.charAt(0).toUpperCase()}
          </div>
          <h1 className="text-2xl font-bold mb-2">{profile.username}</h1>
          <p className="text-gray-500 text-sm mb-6">{profile.id}</p>

          {/* Mutual Check Logic Display */}
          {profile.info ? (
            <div className="bg-yellow-100 text-yellow-800 p-4 rounded mb-4">
              <p>{profile.info}</p>
              <button onClick={followUser} className="mt-2 bg-blue-600 text-white px-4 py-1 rounded text-sm">
                Follow Back
              </button>
            </div>
          ) : (
            <div className="bg-green-100 text-green-800 p-4 rounded text-left">
              <p className="font-bold">Mutual Contact ?</p>
              <pre className="text-xs mt-2 overflow-auto">
                {JSON.stringify(profile.profile || {}, null, 2)}
              </pre>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
EOF

# 17. App.tsx (Router Setup)
cat << 'EOF' > src/App.tsx
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AuthProvider, useAuth } from './context/AuthContext';
import { AuthPage } from './pages/AuthPage';
import { Dashboard } from './pages/Dashboard';
import { GroupDetail } from './pages/GroupDetail';
import { TopicView } from './pages/TopicView';
import { Messages } from './pages/Messages';
import { Profile } from './pages/Profile';

const ProtectedRoute = ({ children }: { children: JSX.Element }) => {
  const { isAuthenticated } = useAuth();
  // Simple check. In real app, wait for loading state.
  return isAuthenticated || localStorage.getItem('token') ? children : <Navigate to="/login" />;
};

function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/login" element={<AuthPage />} />
          <Route path="/" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
          <Route path="/groups/:groupId" element={<ProtectedRoute><GroupDetail /></ProtectedRoute>} />
          <Route path="/topics/:topicId" element={<ProtectedRoute><TopicView /></ProtectedRoute>} />
          <Route path="/messages" element={<ProtectedRoute><Messages /></ProtectedRoute>} />
          <Route path="/users/:userId" element={<ProtectedRoute><Profile /></ProtectedRoute>} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}

export default App;
EOF

echo "? Frontend Setup Complete!"
echo "------------------------------------------------"
echo "To run the frontend:"
echo "1. cd forum-frontend"
echo "2. npm run dev"
echo "------------------------------------------------"
echo "??  IMPORTANT: "
echo "Edit src/utils/api.ts and ensure API_URL matches your backend IP."
echo "If backend is on the same machine, use http://localhost:3000"
EOF