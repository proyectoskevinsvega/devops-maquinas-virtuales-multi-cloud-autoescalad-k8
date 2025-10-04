package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"time"
)

// Estructura para la respuesta de la aplicación
type AppResponse struct {
	Message     string    `json:"message"`
	Timestamp   int64     `json:"timestamp"`
	Version     string    `json:"version"`
	Hostname    string    `json:"hostname"`
	InstanceID  string    `json:"instance_id"`
	Environment string    `json:"environment"`
	Status      string    `json:"status"`
	Uptime      string    `json:"uptime"`
	Load        string    `json:"load"`
	Memory      string    `json:"memory"`
	CPU         string    `json:"cpu"`
}

// Variables globales
var (
	startTime = time.Now()
	version   = "1.0.0"
	hostname  string
)

func init() {
	var err error
	hostname, err = os.Hostname()
	if err != nil {
		hostname = "unknown"
	}
}

// Handler principal - Hola mundo
func helloHandler(w http.ResponseWriter, r *http.Request) {
	response := AppResponse{
		Message:     "¡Hola desde la VM! 🚀",
		Timestamp:   time.Now().Unix(),
		Version:     version,
		Hostname:    hostname,
		InstanceID:  os.Getenv("INSTANCE_ID"),
		Environment: os.Getenv("ENVIRONMENT"),
		Status:      "running",
		Uptime:      time.Since(startTime).String(),
		Load:        "normal",
		Memory:      "available",
		CPU:         "idle",
	}

	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Access-Control-Allow-Origin", "*")
	w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
	w.Header().Set("Access-Control-Allow-Headers", "Content-Type")

	json.NewEncoder(w).Encode(response)
}

// Handler para health check
func healthHandler(w http.ResponseWriter, r *http.Request) {
	response := map[string]interface{}{
		"status":    "healthy",
		"timestamp": time.Now().Unix(),
		"version":   version,
		"hostname":  hostname,
		"uptime":    time.Since(startTime).String(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Handler para información del sistema
func infoHandler(w http.ResponseWriter, r *http.Request) {
	response := AppResponse{
		Message:     "Información del sistema",
		Timestamp:   time.Now().Unix(),
		Version:     version,
		Hostname:    hostname,
		InstanceID:  os.Getenv("INSTANCE_ID"),
		Environment: os.Getenv("ENVIRONMENT"),
		Status:      "running",
		Uptime:      time.Since(startTime).String(),
		Load:        "normal",
		Memory:      "available",
		CPU:         "idle",
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Handler para simular carga
func loadHandler(w http.ResponseWriter, r *http.Request) {
	// Simular procesamiento
	time.Sleep(time.Millisecond * 100)
	
	response := AppResponse{
		Message:     "Procesando carga...",
		Timestamp:   time.Now().Unix(),
		Version:     version,
		Hostname:    hostname,
		InstanceID:  os.Getenv("INSTANCE_ID"),
		Environment: os.Getenv("ENVIRONMENT"),
		Status:      "processing",
		Uptime:      time.Since(startTime).String(),
		Load:        "high",
		Memory:      "in_use",
		CPU:         "busy",
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Handler para métricas
func metricsHandler(w http.ResponseWriter, r *http.Request) {
	response := map[string]interface{}{
		"app": map[string]interface{}{
			"version":     version,
			"hostname":    hostname,
			"instance_id": os.Getenv("INSTANCE_ID"),
			"environment": os.Getenv("ENVIRONMENT"),
			"uptime":      time.Since(startTime).Seconds(),
		},
		"system": map[string]interface{}{
			"status": "running",
			"load":   "normal",
			"memory": "available",
			"cpu":    "idle",
		},
		"timestamp": time.Now().Unix(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Middleware para logging
func loggingMiddleware(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		next(w, r)
		log.Printf("%s %s %s %v", r.Method, r.URL.Path, r.RemoteAddr, time.Since(start))
	}
}

// Middleware para CORS
func corsMiddleware(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		
		if r.Method == "OPTIONS" {
			w.WriteHeader(http.StatusOK)
			return
		}
		
		next(w, r)
	}
}

func main() {
	// Obtener puerto de las variables de entorno
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Configurar rutas
	http.HandleFunc("/", corsMiddleware(loggingMiddleware(helloHandler)))
	http.HandleFunc("/hello", corsMiddleware(loggingMiddleware(helloHandler)))
	http.HandleFunc("/health", corsMiddleware(loggingMiddleware(healthHandler)))
	http.HandleFunc("/info", corsMiddleware(loggingMiddleware(infoHandler)))
	http.HandleFunc("/load", corsMiddleware(loggingMiddleware(loadHandler)))
	http.HandleFunc("/metrics", corsMiddleware(loggingMiddleware(metricsHandler)))

	// Log de inicio
	log.Printf("🚀 Aplicación iniciando en puerto %s", port)
	log.Printf("📡 Hostname: %s", hostname)
	log.Printf("🔧 Versión: %s", version)
	log.Printf("🌍 Entorno: %s", os.Getenv("ENVIRONMENT"))
	log.Printf("🆔 Instance ID: %s", os.Getenv("INSTANCE_ID"))
	
	log.Println("📋 Endpoints disponibles:")
	log.Println("  GET /        - Hola mundo")
	log.Println("  GET /hello   - Hola mundo")
	log.Println("  GET /health  - Health check")
	log.Println("  GET /info    - Información del sistema")
	log.Println("  GET /load    - Simular carga")
	log.Println("  GET /metrics - Métricas")

	// Iniciar servidor
	log.Printf("✅ Servidor iniciado en http://0.0.0.0:%s", port)
	if err := http.ListenAndServe(":"+port, nil); err != nil {
		log.Fatal("❌ Error iniciando servidor:", err)
	}
}
