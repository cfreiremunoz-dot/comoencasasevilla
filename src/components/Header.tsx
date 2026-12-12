import { useState, useEffect } from "react";
import { Link, NavLink, useLocation } from "@/lib/router-compat";
import { Menu, X } from "lucide-react";
import { Button } from "@/components/ui/button";

const navItems = [
  { to: "/explora", label: "Explora" },
  { to: "/rutas", label: "Rutas" },
  { to: "/experiencias", label: "Experiencias" },
  { to: "/guia", label: "Guías" },
  { to: "/comunidad", label: "Comunidad" },
  { to: "/noticias", label: "Noticias" },
  { to: "/asistente", label: "Asistente" },
  { to: "/sobre", label: "Sobre el proyecto" },
];

export function Header() {
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);
  const location = useLocation();

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 16);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    setOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    document.body.style.overflow = open ? "hidden" : "";
    return () => {
      document.body.style.overflow = "";
    };
  }, [open]);

  return (
    <header
      className={`fixed top-0 left-0 right-0 z-50 transition-all duration-300 ${
        scrolled
          ? "bg-crema-100/95 backdrop-blur-md shadow-sm shadow-tinta-900/5"
          : "bg-crema-100/[0.88] backdrop-blur-md shadow-sm shadow-tinta-900/5"
      }`}
    >
      <div className="container-page flex h-16 items-center justify-between gap-3 sm:h-20 md:gap-2 md:px-5 lg:px-8">
        <Link
          to="/"
          className="flex shrink-0 items-center gap-2.5 transition-opacity hover:opacity-80"
          aria-label="Inicio"
        >
          <span className="flex h-12 w-12 shrink-0 items-center justify-center overflow-hidden rounded-full sm:h-14 sm:w-14">
            <img
              src="/logo-comoencasa-circle.png"
              alt="Logo ComoEnCasa"
              className="h-full w-full object-cover"
            />
          </span>
          <span className="flex flex-col leading-none">
            <span className="font-serif text-base font-semibold tracking-tight text-tinta-800 sm:text-lg">
              ComoEnCasa
            </span>
            <span className="mt-1 text-[10px] font-medium tracking-wide text-terracota-500 sm:text-[11px] md:hidden xl:block">
              Vive Sevilla, vive ComoEnCasa
            </span>
          </span>
        </Link>

        <nav aria-label="Navegación principal" className="hidden min-w-0 flex-wrap items-center justify-end gap-x-0.5 gap-y-1 md:flex xl:gap-1">
          {navItems.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              className={({ isActive }) =>
                `whitespace-nowrap rounded-full px-2 py-2 text-sm font-medium transition-colors duration-200 xl:px-4 ${
                  isActive
                    ? "bg-terracota-50 text-terracota-700"
                    : "text-tinta-600 hover:bg-crema-200 hover:text-tinta-800"
                }`
              }
            >
              {item.label}
            </NavLink>
          ))}
        </nav>

        <Button
          variant="ghost"
          size="icon"
          className="h-10 w-10 shrink-0 rounded-full text-tinta-700 hover:bg-crema-200 md:hidden [&_svg]:size-6"
          onClick={() => setOpen((v) => !v)}
          aria-expanded={open}
          aria-label={open ? "Cerrar menú" : "Abrir menú"}
        >
          {open ? <X className="h-6 w-6" /> : <Menu className="h-6 w-6" />}
        </Button>
      </div>

      {/* Menú móvil */}
      {open && (
        <div className="absolute left-0 right-0 top-16 z-40 max-h-[calc(100dvh-5rem)] overflow-y-auto rounded-b-2xl bg-terracota-600 shadow-xl sm:top-20 md:hidden">
          <nav className="container-page flex flex-col gap-1 py-6 animate-slide-down">
            {navItems.map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  `rounded-xl px-4 py-3.5 text-lg font-medium transition-colors ${
                    isActive
                      ? "bg-crema-50 text-terracota-700"
                      : "text-crema-50 hover:bg-terracota-700"
                  }`
                }
              >
                {item.label}
              </NavLink>
            ))}
          </nav>
        </div>
      )}
    </header>
  );
}
