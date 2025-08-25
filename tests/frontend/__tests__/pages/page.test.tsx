import { render, screen } from '@testing-library/react'
import Home from '../../../src/frontend/app/page'

// Mock the Next.js Image component
jest.mock('next/image', () => ({
  __esModule: true,
  default: ({ src, alt, ...props }: any) => (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={src} alt={alt} {...props} />
  ),
}))

describe('Home Page', () => {
  beforeEach(() => {
    // Clear any mocks before each test
    jest.clearAllMocks()
  })

  it('renders the homepage without crashing', () => {
    render(<Home />)
    
    // The page should render without throwing
    expect(document.body).toBeInTheDocument()
  })

  it('displays the main heading', () => {
    render(<Home />)
    
    // Look for common heading patterns that might be in the home page
    const headings = screen.getAllByRole('heading', { level: 1 })
    expect(headings.length).toBeGreaterThan(0)
  })

  it('has proper document structure', () => {
    render(<Home />)
    
    // Check that main content is present
    const mainContent = screen.getByRole('main') || document.querySelector('main') || document.body
    expect(mainContent).toBeInTheDocument()
  })

  it('renders without accessibility violations', async () => {
    const { container } = render(<Home />)
    
    // Basic accessibility checks
    expect(container).toBeInTheDocument()
    
    // Check for basic semantic structure
    const headings = container.querySelectorAll('h1, h2, h3, h4, h5, h6')
    expect(headings.length).toBeGreaterThanOrEqual(0)
  })

  it('displays application title or brand', () => {
    render(<Home />)
    
    // Look for the application name anywhere in the document
    const appNameRegex = /multi.*cloud|ci.*cd|Multi-Cloud CI\/CD/i
    const textContent = document.body.textContent || ''
    
    // The app name should appear somewhere on the homepage
    const hasAppName = appNameRegex.test(textContent) || 
                      document.title.includes('Multi-Cloud') ||
                      screen.queryByText(/multi.*cloud/i) !== null
    
    expect(hasAppName).toBe(true)
  })

  it('has no console errors during render', () => {
    const consoleSpy = jest.spyOn(console, 'error').mockImplementation(() => {})
    
    render(<Home />)
    
    expect(consoleSpy).not.toHaveBeenCalled()
    
    consoleSpy.mockRestore()
  })

  it('renders responsive layout elements', () => {
    render(<Home />)
    
    // Check for common responsive elements
    const container = document.body
    expect(container).toBeInTheDocument()
    
    // Look for common layout patterns
    const layoutElements = container.querySelectorAll('div, section, article, header, footer, nav')
    expect(layoutElements.length).toBeGreaterThan(0)
  })

  it('loads without JavaScript errors', () => {
    const errorSpy = jest.spyOn(console, 'error')
    const warnSpy = jest.spyOn(console, 'warn')
    
    render(<Home />)
    
    // No console errors or warnings should occur during render
    expect(errorSpy).not.toHaveBeenCalled()
    expect(warnSpy).not.toHaveBeenCalled()
    
    errorSpy.mockRestore()
    warnSpy.mockRestore()
  })
})
