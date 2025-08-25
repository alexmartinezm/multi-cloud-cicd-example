import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'Multi-Cloud CI/CD Pipeline',
  description: 'Enterprise-grade CI/CD pipeline demonstrating automated deployment to Azure AKS and AWS EKS',
  keywords: ['DevOps', 'CI/CD', 'Multi-Cloud', 'Azure', 'AWS', 'Kubernetes'],
  authors: [{ name: 'DevOps Team' }],
  viewport: 'width=device-width, initial-scale=1',
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body className="min-h-screen bg-gray-50 text-gray-900">
        <header className="bg-white shadow-sm border-b">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="flex justify-between items-center py-4">
              <div className="flex items-center">
                <h1 className="text-2xl font-bold text-blue-600">
                  Multi-Cloud CI/CD
                </h1>
              </div>
              <div className="flex items-center space-x-4">
                <span className="text-sm text-gray-500">
                  v{process.env.NEXT_PUBLIC_APP_VERSION}
                </span>
                <div className="h-2 w-2 bg-green-400 rounded-full" title="System Status: Healthy"></div>
              </div>
            </div>
          </div>
        </header>
        
        <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          {children}
        </main>

        <footer className="bg-white border-t mt-16">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
            <div className="text-center text-sm text-gray-500">
              <p>© 2024 Multi-Cloud CI/CD Pipeline. Built with ❤️ for enterprise DevOps teams.</p>
            </div>
          </div>
        </footer>
      </body>
    </html>
  );
}
